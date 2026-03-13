-- ============================================================
-- Integrated Road Accident Analysis System
-- Concurrency Control & Locking Strategies
-- ============================================================

USE DBMS;

-- ============================================================
-- 1. Pessimistic Locking Examples
-- ============================================================

-- 1.1 SELECT FOR UPDATE - Lock rows for update
-- Use case: Updating accident statistics while preventing concurrent modifications

-- Lock specific accident record for update
SELECT accident_id, severity, num_injured, num_fatalities
FROM Accident
WHERE accident_id = 1
FOR UPDATE;

-- 1.2 SELECT FOR SHARE - Allow reads but block writes
-- Use case: Reading accident data while ensuring consistency during reports

SELECT a.accident_id, a.report_no, l.city, l.road_name
FROM Accident a
JOIN Location l ON a.location_id = l.location_id
WHERE a.occurred_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)
FOR SHARE;

-- ============================================================
-- 2. Optimistic Locking with Version Column
-- ============================================================

-- Add version column for optimistic locking
ALTER TABLE Accident ADD COLUMN version INT DEFAULT 0;

-- Stored procedure for optimistic update
DELIMITER //

CREATE PROCEDURE UpdateAccidentOptimistic(
    IN p_accident_id INT,
    IN p_new_severity VARCHAR(20),
    IN p_current_version INT
)
BEGIN
    DECLARE v_rows_updated INT;
    
    START TRANSACTION;
    
    UPDATE Accident 
    SET severity = p_new_severity,
        version = version + 1
    WHERE accident_id = p_accident_id 
    AND version = p_current_version;
    
    SET v_rows_updated = ROW_COUNT();
    
    IF v_rows_updated = 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Record was modified by another transaction. Please retry.';
    ELSE
        COMMIT;
        SELECT 'Update successful' AS result, version AS new_version
        FROM Accident WHERE accident_id = p_accident_id;
    END IF;
END //

DELIMITER ;

-- ============================================================
-- 3. Table-Level Locking
-- ============================================================

-- 3.1 READ LOCK - Block writes, allow reads
-- Use case: Generating reports without data modification

LOCK TABLES Accident READ, Location READ, Weather READ;
-- Perform read operations...
-- SELECT * FROM Accident WHERE ...
UNLOCK TABLES;

-- 3.2 WRITE LOCK - Exclusive access
-- Use case: Bulk data import operations

LOCK TABLES Accident WRITE, Vehicle WRITE, Person WRITE;
-- Perform write operations...
UNLOCK TABLES;

-- ============================================================
-- 4. Deadlock Prevention Strategies
-- ============================================================

-- 4.1 Consistent Lock Ordering Procedure
-- Always lock tables in the same order: Location → Weather → Accident → Vehicle → Person

DELIMITER //

CREATE PROCEDURE UpdateAccidentWithConsistentLocking(
    IN p_accident_id INT,
    IN p_location_id INT,
    IN p_weather_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    -- Always lock in consistent order to prevent deadlocks
    IF p_location_id IS NOT NULL THEN
        SELECT * FROM Location WHERE location_id = p_location_id FOR UPDATE;
    END IF;
    
    IF p_weather_id IS NOT NULL THEN
        SELECT * FROM Weather WHERE weather_id = p_weather_id FOR UPDATE;
    END IF;
    
    SELECT * FROM Accident WHERE accident_id = p_accident_id FOR UPDATE;
    
    SELECT * FROM Vehicle WHERE accident_id = p_accident_id FOR UPDATE;
    
    SELECT * FROM Person WHERE accident_id = p_accident_id FOR UPDATE;
    
    -- Perform updates...
    
    COMMIT;
END //

DELIMITER ;

-- 4.2 Timeout Configuration
-- Set lock wait timeout to prevent indefinite blocking

SET SESSION innodb_lock_wait_timeout = 10;  -- 10 seconds

-- ============================================================
-- 5. Isolation Level Demonstrations
-- ============================================================

-- 5.1 READ UNCOMMITTED (Dirty Reads Allowed)
SET SESSION TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

START TRANSACTION;
SELECT * FROM Accident WHERE accident_id = 1;  -- May see uncommitted changes
COMMIT;

-- 5.2 READ COMMITTED (Default for many systems)
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;

START TRANSACTION;
SELECT * FROM Accident WHERE accident_id = 1;  -- Only committed data
COMMIT;

-- 5.3 REPEATABLE READ (Default for MySQL InnoDB)
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;

START TRANSACTION;
SELECT * FROM Accident WHERE accident_id = 1;  -- Same result on re-read
-- Other transactions can insert new rows (phantom reads possible)
COMMIT;

-- 5.4 SERIALIZABLE (Strictest)
SET SESSION TRANSACTION ISOLATION LEVEL SERIALIZABLE;

START TRANSACTION;
SELECT * FROM Accident WHERE severity = 'Fatal';  -- Locks entire range
COMMIT;

-- Reset to default
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;

-- ============================================================
-- 6. Concurrent Update Handling
-- ============================================================

DELIMITER //

CREATE PROCEDURE IncrementAccidentCounter(
    IN p_accident_id INT,
    IN p_counter_type VARCHAR(20)  -- 'vehicles', 'injured', 'fatalities'
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    CASE p_counter_type
        WHEN 'vehicles' THEN
            UPDATE Accident SET num_vehicles = num_vehicles + 1 
            WHERE accident_id = p_accident_id;
        WHEN 'injured' THEN
            UPDATE Accident SET num_injured = num_injured + 1 
            WHERE accident_id = p_accident_id;
        WHEN 'fatalities' THEN
            UPDATE Accident SET num_fatalities = num_fatalities + 1 
            WHERE accident_id = p_accident_id;
    END CASE;
    
    COMMIT;
END //

DELIMITER ;

-- ============================================================
-- 7. Gap Locking Prevention (for high concurrency)
-- ============================================================

-- Use unique indexes to enable record locks instead of gap locks
-- This improves concurrency for insert operations

-- Example: Ensure unique report numbers
ALTER TABLE Accident ADD UNIQUE INDEX idx_unique_report (report_no);

-- ============================================================
-- 8. Monitoring Lock Waits
-- ============================================================

-- Query to check current locks and waiting transactions
SELECT 
    r.trx_id waiting_trx_id,
    r.trx_mysql_thread_id waiting_thread,
    r.trx_query waiting_query,
    b.trx_id blocking_trx_id,
    b.trx_mysql_thread_id blocking_thread,
    b.trx_query blocking_query
FROM information_schema.innodb_lock_waits w
INNER JOIN information_schema.innodb_trx b ON b.trx_id = w.blocking_trx_id
INNER JOIN information_schema.innodb_trx r ON r.trx_id = w.requesting_trx_id;

-- Query to check lock status
SELECT 
    lock_id,
    lock_trx_id,
    lock_mode,
    lock_type,
    lock_table,
    lock_index
FROM information_schema.innodb_locks;

-- ============================================================
-- 9. Best Practices Summary
-- ============================================================

/*
1. Keep transactions as short as possible
2. Access tables and rows in a consistent order
3. Use appropriate isolation levels for the use case
4. Use indexes to reduce lock contention
5. Consider optimistic locking for low-conflict scenarios
6. Set appropriate lock wait timeouts
7. Monitor for deadlocks and handle them in application code
8. Use SELECT FOR UPDATE only when necessary
9. Commit or rollback transactions promptly
10. Avoid user interaction within transactions
*/
