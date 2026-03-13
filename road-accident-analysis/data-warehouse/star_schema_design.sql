-- ============================================================
-- Integrated Road Accident Analysis System
-- Data Warehouse Star Schema Design
-- ============================================================

-- Create separate database for data warehouse
CREATE DATABASE IF NOT EXISTS DBMS_DW;

USE DBMS_DW;

-- ============================================================
-- Dimension Tables
-- ============================================================

-- 1. Date Dimension
CREATE TABLE IF NOT EXISTS DimDate (
    date_key INT PRIMARY KEY,           -- YYYYMMDD format
    full_date DATE NOT NULL,
    day_of_week TINYINT,
    day_name VARCHAR(10),
    day_of_month TINYINT,
    day_of_year SMALLINT,
    week_of_year TINYINT,
    month_number TINYINT,
    month_name VARCHAR(10),
    quarter TINYINT,
    year_number SMALLINT,
    fiscal_quarter TINYINT,
    is_weekend BOOLEAN,
    is_holiday BOOLEAN,
    holiday_name VARCHAR(50)
);

-- 2. Time Dimension
CREATE TABLE IF NOT EXISTS DimTime (
    time_key INT PRIMARY KEY,           -- HHMMSS format
    full_time TIME NOT NULL,
    hour TINYINT,
    minute TINYINT,
    second TINYINT,
    am_pm CHAR(2),
    time_of_day VARCHAR(20),            -- Morning, Afternoon, Evening, Night
    is_rush_hour BOOLEAN
);

-- 3. Location Dimension
CREATE TABLE IF NOT EXISTS DimLocation (
    location_key INT PRIMARY KEY AUTO_INCREMENT,
    location_id INT,                    -- Reference to OLTP
    latitude DECIMAL(10,6),
    longitude DECIMAL(10,6),
    wkt VARCHAR(100),
    road_name VARCHAR(100),
    city VARCHAR(50),
    district VARCHAR(50),
    state VARCHAR(50),
    postal_code VARCHAR(15),
    region VARCHAR(50),                 -- Derived: Urban/Suburban/Rural
    traffic_density_rating VARCHAR(20), -- Derived: High/Medium/Low
    effective_date DATE,
    expiration_date DATE,
    is_current BOOLEAN DEFAULT TRUE
);

-- 4. Weather Dimension
CREATE TABLE IF NOT EXISTS DimWeather (
    weather_key INT PRIMARY KEY AUTO_INCREMENT,
    weather_id INT,                     -- Reference to OLTP
    temp_range VARCHAR(20),             -- Derived: Cold/Mild/Hot
    precipitation_level VARCHAR(20),    -- Derived: None/Light/Heavy
    visibility_level VARCHAR(20),       -- Derived: Poor/Fair/Good
    wind_level VARCHAR(20),             -- Derived: Calm/Breezy/Windy
    weather_category VARCHAR(30),       -- Derived: Clear/Cloudy/Rain/Snow/etc
    weather_desc VARCHAR(50)
);

-- 5. Vehicle Dimension
CREATE TABLE IF NOT EXISTS DimVehicle (
    vehicle_key INT PRIMARY KEY AUTO_INCREMENT,
    vehicle_id INT,                     -- Reference to OLTP
    vehicle_type VARCHAR(40),
    vehicle_make VARCHAR(50),
    vehicle_model VARCHAR(50),
    vehicle_year INT,
    vehicle_age_category VARCHAR(20),   -- Derived: New/Moderate/Old
    vehicle_category VARCHAR(30)        -- Derived: Passenger/Commercial/etc
);

-- 6. Person Dimension
CREATE TABLE IF NOT EXISTS DimPerson (
    person_key INT PRIMARY KEY AUTO_INCREMENT,
    person_id INT,                      -- Reference to OLTP
    role VARCHAR(30),
    age INT,
    age_group VARCHAR(20),              -- Derived: Child/Young/Adult/Senior
    sex VARCHAR(10),
    injury_severity VARCHAR(30)
);

-- 7. Accident Type Dimension
CREATE TABLE IF NOT EXISTS DimAccidentType (
    accident_type_key INT PRIMARY KEY AUTO_INCREMENT,
    severity VARCHAR(20),
    collision_type VARCHAR(50),
    road_condition VARCHAR(50),
    light_condition VARCHAR(50),
    alcohol_involved BOOLEAN,
    accident_category VARCHAR(50)       -- Derived classification
);

-- ============================================================
-- Fact Table
-- ============================================================

CREATE TABLE IF NOT EXISTS FactAccident (
    accident_key INT PRIMARY KEY AUTO_INCREMENT,
    
    -- Foreign Keys to Dimensions
    date_key INT NOT NULL,
    time_key INT NOT NULL,
    location_key INT NOT NULL,
    weather_key INT,
    accident_type_key INT NOT NULL,
    
    -- Degenerate Dimensions
    report_no VARCHAR(50),
    
    -- Measures
    response_time_minutes INT,
    estimated_damage DECIMAL(12,2),
    num_vehicles_involved INT,
    num_persons_involved INT,
    num_injured INT,
    num_fatalities INT,
    
    -- Calculated Measures
    severity_score INT,                 -- Derived metric
    economic_impact_score DECIMAL(10,2), -- Derived metric
    
    -- Metadata
    etl_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    source_system VARCHAR(50) DEFAULT 'DBMS_OLTP',
    
    -- Foreign Key Constraints
    FOREIGN KEY (date_key) REFERENCES DimDate(date_key),
    FOREIGN KEY (time_key) REFERENCES DimTime(time_key),
    FOREIGN KEY (location_key) REFERENCES DimLocation(location_key),
    FOREIGN KEY (weather_key) REFERENCES DimWeather(weather_key),
    FOREIGN KEY (accident_type_key) REFERENCES DimAccidentType(accident_type_key)
);

-- ============================================================
-- Bridge Tables for Many-to-Many Relationships
-- ============================================================

-- Bridge: Accident-Vehicle (One accident can have multiple vehicles)
CREATE TABLE IF NOT EXISTS BridgeAccidentVehicle (
    accident_key INT,
    vehicle_key INT,
    vehicle_count INT DEFAULT 1,
    PRIMARY KEY (accident_key, vehicle_key),
    FOREIGN KEY (accident_key) REFERENCES FactAccident(accident_key),
    FOREIGN KEY (vehicle_key) REFERENCES DimVehicle(vehicle_key)
);

-- Bridge: Accident-Person (One accident can have multiple persons)
CREATE TABLE IF NOT EXISTS BridgeAccidentPerson (
    accident_key INT,
    person_key INT,
    person_count INT DEFAULT 1,
    PRIMARY KEY (accident_key, person_key),
    FOREIGN KEY (accident_key) REFERENCES FactAccident(accident_key),
    FOREIGN KEY (person_key) REFERENCES DimPerson(person_key)
);

-- ============================================================
-- Aggregate Tables for Performance
-- ============================================================

-- Monthly Accident Summary
CREATE TABLE IF NOT EXISTS AggAccidentMonthly (
    year_month INT,                     -- YYYYMM format
    location_key INT,
    accident_type_key INT,
    
    total_accidents INT,
    total_injured INT,
    total_fatalities INT,
    total_damage DECIMAL(15,2),
    avg_response_time DECIMAL(8,2),
    
    PRIMARY KEY (year_month, location_key, accident_type_key)
);

-- Daily Accident Summary by Location
CREATE TABLE IF NOT EXISTS AggAccidentDaily (
    date_key INT,
    location_key INT,
    
    accident_count INT,
    injured_count INT,
    fatality_count INT,
    vehicle_count INT,
    
    PRIMARY KEY (date_key, location_key)
);

-- ============================================================
-- Indexes for Query Performance
-- ============================================================

CREATE INDEX idx_fact_date ON FactAccident(date_key);
CREATE INDEX idx_fact_location ON FactAccident(location_key);
CREATE INDEX idx_fact_weather ON FactAccident(weather_key);
CREATE INDEX idx_fact_type ON FactAccident(accident_type_key);

-- ============================================================
-- ETL Stored Procedures
-- ============================================================

DELIMITER //

-- Procedure to populate Date Dimension
CREATE PROCEDURE PopulateDimDate(IN start_date DATE, IN end_date DATE)
BEGIN
    DECLARE current_date DATE DEFAULT start_date;
    
    WHILE current_date <= end_date DO
        INSERT INTO DimDate (
            date_key, full_date, day_of_week, day_name, day_of_month,
            day_of_year, week_of_year, month_number, month_name, quarter,
            year_number, is_weekend
        ) VALUES (
            DATE_FORMAT(current_date, '%Y%m%d'),
            current_date,
            DAYOFWEEK(current_date),
            DAYNAME(current_date),
            DAYOFMONTH(current_date),
            DAYOFYEAR(current_date),
            WEEKOFYEAR(current_date),
            MONTH(current_date),
            MONTHNAME(current_date),
            QUARTER(current_date),
            YEAR(current_date),
            DAYOFWEEK(current_date) IN (1, 7)
        )
        ON DUPLICATE KEY UPDATE date_key = date_key;
        
        SET current_date = DATE_ADD(current_date, INTERVAL 1 DAY);
    END WHILE;
END //

-- Procedure to populate Time Dimension
CREATE PROCEDURE PopulateDimTime()
BEGIN
    DECLARE current_time TIME DEFAULT '00:00:00';
    DECLARE v_time_key INT;
    DECLARE v_hour INT;
    
    WHILE current_time < '24:00:00' DO
        SET v_time_key = TIME_FORMAT(current_time, '%H%i%s');
        SET v_hour = HOUR(current_time);
        
        INSERT INTO DimTime (
            time_key, full_time, hour, minute, second, am_pm,
            time_of_day, is_rush_hour
        ) VALUES (
            v_time_key,
            current_time,
            v_hour,
            MINUTE(current_time),
            SECOND(current_time),
            IF(v_hour < 12, 'AM', 'PM'),
            CASE 
                WHEN v_hour BETWEEN 6 AND 11 THEN 'Morning'
                WHEN v_hour BETWEEN 12 AND 17 THEN 'Afternoon'
                WHEN v_hour BETWEEN 18 AND 21 THEN 'Evening'
                ELSE 'Night'
            END,
            v_hour IN (7, 8, 9, 17, 18, 19)
        )
        ON DUPLICATE KEY UPDATE time_key = time_key;
        
        SET current_time = DATE_ADD(current_time, INTERVAL 1 MINUTE);
    END WHILE;
END //

-- Procedure to load data from OLTP to DW
CREATE PROCEDURE LoadFactAccidents()
BEGIN
    INSERT INTO FactAccident (
        date_key, time_key, location_key, weather_key, accident_type_key,
        report_no, response_time_minutes, estimated_damage,
        num_vehicles_involved, num_persons_involved, num_injured, num_fatalities
    )
    SELECT 
        DATE_FORMAT(a.occurred_at, '%Y%m%d'),
        TIME_FORMAT(a.occurred_at, '%H%i%s'),
        dl.location_key,
        dw.weather_key,
        dat.accident_type_key,
        a.report_no,
        a.response_time_minutes,
        a.estimated_damage,
        a.num_vehicles,
        (SELECT COUNT(*) FROM DBMS.Person p WHERE p.accident_id = a.accident_id),
        a.num_injured,
        a.num_fatalities
    FROM DBMS.Accident a
    LEFT JOIN DimLocation dl ON a.location_id = dl.location_id AND dl.is_current = TRUE
    LEFT JOIN DimWeather dw ON a.weather_id = dw.weather_id
    LEFT JOIN DimAccidentType dat ON a.severity = dat.severity 
        AND a.collision_type = dat.collision_type
        AND a.road_condition = dat.road_condition
        AND a.light_condition = dat.light_condition
        AND a.alcohol_involved_flag = dat.alcohol_involved
    WHERE a.created_at >= DATE_SUB(NOW(), INTERVAL 1 DAY);
END //

DELIMITER ;

-- ============================================================
-- Sample Queries for Analytics
-- ============================================================

-- 1. Accident trends by month
/*
SELECT 
    d.year_number, d.month_name,
    COUNT(*) as total_accidents,
    SUM(f.num_fatalities) as total_fatalities,
    AVG(f.estimated_damage) as avg_damage
FROM FactAccident f
JOIN DimDate d ON f.date_key = d.date_key
GROUP BY d.year_number, d.month_number, d.month_name
ORDER BY d.year_number, d.month_number;
*/

-- 2. Accidents by weather condition
/*
SELECT 
    w.weather_category,
    COUNT(*) as accident_count,
    AVG(f.num_injured) as avg_injuries
FROM FactAccident f
JOIN DimWeather w ON f.weather_key = w.weather_key
GROUP BY w.weather_category;
*/

-- 3. Hotspot analysis by location
/*
SELECT 
    l.city, l.road_name,
    COUNT(*) as accident_count,
    SUM(f.num_fatalities) as fatalities
FROM FactAccident f
JOIN DimLocation l ON f.location_key = l.location_key
GROUP BY l.city, l.road_name
HAVING COUNT(*) > 10
ORDER BY accident_count DESC;
*/

-- 4. Time-based analysis
/*
SELECT 
    t.time_of_day,
    COUNT(*) as accident_count,
    AVG(f.response_time_minutes) as avg_response_time
FROM FactAccident f
JOIN DimTime t ON f.time_key = t.time_key
GROUP BY t.time_of_day;
*/
