-- ============================================================
-- Integrated Road Accident Analysis System
-- Transaction Examples
-- ============================================================

USE DBMS;

-- ============================================================
-- Transaction 1: Register New Accident with All Details
-- ============================================================
-- This transaction ensures atomicity when recording a complete accident
-- Either all data is saved, or nothing is saved (rollback on error)

DELIMITER //

CREATE PROCEDURE RegisterAccident(
    IN p_report_no VARCHAR(50),
    IN p_occurred_at DATETIME,
    IN p_latitude DECIMAL(10,6),
    IN p_longitude DECIMAL(10,6),
    IN p_road_name VARCHAR(100),
    IN p_city VARCHAR(50),
    IN p_severity VARCHAR(20),
    IN p_collision_type VARCHAR(50),
    IN p_weather_desc VARCHAR(50),
    IN p_temp_c DECIMAL(5,2)
)
BEGIN
    DECLARE v_location_id INT;
    DECLARE v_weather_id INT;
    DECLARE v_accident_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    -- Step 1: Insert Location
    INSERT INTO Location (latitude, longitude, road_name, city)
    VALUES (p_latitude, p_longitude, p_road_name, p_city);
    SET v_location_id = LAST_INSERT_ID();
    
    -- Step 2: Insert Weather Record
    INSERT INTO Weather (observed_at, latitude, longitude, weather_desc, temp_c)
    VALUES (p_occurred_at, p_latitude, p_longitude, p_weather_desc, p_temp_c);
    SET v_weather_id = LAST_INSERT_ID();
    
    -- Step 3: Insert Accident Record
    INSERT INTO Accident (report_no, occurred_at, location_id, severity, 
                         collision_type, weather_id)
    VALUES (p_report_no, p_occurred_at, v_location_id, p_severity, 
            p_collision_type, v_weather_id);
    SET v_accident_id = LAST_INSERT_ID();
    
    COMMIT;
    
    SELECT v_accident_id AS new_accident_id;
END //

DELIMITER ;

-- ============================================================
-- Transaction 2: Add Vehicle to Accident
-- ============================================================
-- Updates both Vehicle table and accident statistics atomically

DELIMITER //

CREATE PROCEDURE AddVehicleToAccident(
    IN p_accident_id INT,
    IN p_vehicle_type VARCHAR(40),
    IN p_vehicle_make VARCHAR(50),
    IN p_vehicle_model VARCHAR(50),
    IN p_vehicle_year INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    -- Insert vehicle record
    INSERT INTO Vehicle (accident_id, vehicle_type, vehicle_make, vehicle_model, vehicle_year)
    VALUES (p_accident_id, p_vehicle_type, p_vehicle_make, p_vehicle_model, p_vehicle_year);
    
    -- Update accident vehicle count
    UPDATE Accident 
    SET num_vehicles = num_vehicles + 1
    WHERE accident_id = p_accident_id;
    
    COMMIT;
END //

DELIMITER ;

-- ============================================================
-- Transaction 3: Add Person to Accident
-- ============================================================
-- Updates both Person table and accident injury statistics atomically

DELIMITER //

CREATE PROCEDURE AddPersonToAccident(
    IN p_accident_id INT,
    IN p_role VARCHAR(30),
    IN p_age INT,
    IN p_sex VARCHAR(10),
    IN p_injury_severity VARCHAR(30)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    -- Insert person record
    INSERT INTO Person (accident_id, role, age, sex, injury_severity)
    VALUES (p_accident_id, p_role, p_age, p_sex, p_injury_severity);
    
    -- Update accident statistics based on injury severity
    IF p_injury_severity = 'Fatal' THEN
        UPDATE Accident 
        SET num_fatalities = num_fatalities + 1,
            num_injured = num_injured + 1
        WHERE accident_id = p_accident_id;
    ELSEIF p_injury_severity IN ('Serious', 'Minor') THEN
        UPDATE Accident 
        SET num_injured = num_injured + 1
        WHERE accident_id = p_accident_id;
    END IF;
    
    COMMIT;
END //

DELIMITER ;

-- ============================================================
-- Transaction 4: Delete Accident Cascade
-- ============================================================
-- Safely removes an accident and all related records

DELIMITER //

CREATE PROCEDURE DeleteAccident(
    IN p_accident_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    -- Delete related persons (cascade)
    DELETE FROM Person WHERE accident_id = p_accident_id;
    
    -- Delete related vehicles (cascade)
    DELETE FROM Vehicle WHERE accident_id = p_accident_id;
    
    -- Delete accident record
    DELETE FROM Accident WHERE accident_id = p_accident_id;
    
    COMMIT;
END //

DELIMITER ;

-- ============================================================
-- Transaction 5: Update Accident Severity with Audit
-- ============================================================
-- Demonstrates SAVEPOINT usage for partial rollback capability

DELIMITER //

CREATE PROCEDURE UpdateAccidentSeverity(
    IN p_accident_id INT,
    IN p_new_severity VARCHAR(20)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
    START TRANSACTION;
    
    SAVEPOINT before_update;
    
    -- Update accident severity
    UPDATE Accident 
    SET severity = p_new_severity
    WHERE accident_id = p_accident_id;
    
    -- Validate: Fatal accidents must have at least 1 fatality
    IF p_new_severity = 'Fatal' THEN
        IF (SELECT num_fatalities FROM Accident WHERE accident_id = p_accident_id) = 0 THEN
            ROLLBACK TO SAVEPOINT before_update;
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Fatal accidents must have at least 1 fatality';
        END IF;
    END IF;
    
    COMMIT;
END //

DELIMITER ;

-- ============================================================
-- Transaction 6: Batch Import with Error Handling
-- ============================================================
-- Demonstrates handling multiple inserts with continue on error

DELIMITER //

CREATE PROCEDURE BatchImportVehicles(
    IN p_accident_id INT
)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE error_count INT DEFAULT 0;
    DECLARE v_type VARCHAR(40);
    DECLARE v_make VARCHAR(50);
    DECLARE v_model VARCHAR(50);
    DECLARE v_year INT;
    
    -- Cursor would iterate through temp table in real implementation
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        SET error_count = error_count + 1;
        ROLLBACK;
    END;
    
    START TRANSACTION;
    
    -- Example batch insert
    INSERT INTO Vehicle (accident_id, vehicle_type, vehicle_make, vehicle_model, vehicle_year)
    VALUES 
        (p_accident_id, 'Car', 'Toyota', 'Camry', 2020),
        (p_accident_id, 'Truck', 'Ford', 'F-150', 2019);
    
    IF error_count > 0 THEN
        ROLLBACK;
        SELECT 'Batch import failed' AS status;
    ELSE
        COMMIT;
        SELECT 'Batch import successful' AS status;
    END IF;
END //

DELIMITER ;

-- ============================================================
-- Sample Usage Examples
-- ============================================================

-- Register a new accident:
-- CALL RegisterAccident('RPT-2024-001', '2024-01-15 14:30:00', 40.7128, -74.0060, 
--                       'Main St', 'New York', 'Serious', 'Rear-end', 'Clear', 22.5);

-- Add a vehicle:
-- CALL AddVehicleToAccident(1, 'Sedan', 'Honda', 'Accord', 2021);

-- Add a person:
-- CALL AddPersonToAccident(1, 'Driver', 35, 'Male', 'Serious');

-- Delete an accident:
-- CALL DeleteAccident(1);
