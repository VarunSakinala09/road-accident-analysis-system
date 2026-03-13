-- ============================================================
-- Integrated Road Accident Analysis System
-- Database Schema Creation Script
-- ============================================================

CREATE DATABASE IF NOT EXISTS DBMS;

USE DBMS;

-- ============================================================
-- Table: Location
-- Stores geographical and address information
-- ============================================================
CREATE TABLE IF NOT EXISTS Location (
    location_id INT PRIMARY KEY AUTO_INCREMENT,
    latitude DECIMAL(10,6) NOT NULL,
    longitude DECIMAL(10,6) NOT NULL,
    wkt VARCHAR(100),
    road_name VARCHAR(100),
    city VARCHAR(50),
    district VARCHAR(50),
    state VARCHAR(50),
    postal_code VARCHAR(15),
    INDEX idx_location_coords (latitude, longitude),
    INDEX idx_location_city (city),
    INDEX idx_location_state (state)
);

-- ============================================================
-- Table: Weather
-- Stores meteorological conditions
-- ============================================================
CREATE TABLE IF NOT EXISTS Weather (
    weather_id INT PRIMARY KEY AUTO_INCREMENT,
    observed_at DATETIME NOT NULL,
    latitude DECIMAL(10,6),
    longitude DECIMAL(10,6),
    temp_c DECIMAL(5,2),
    precipitation_mm DECIMAL(6,2),
    visibility_m INT,
    wind_speed_mps DECIMAL(5,2),
    weather_desc VARCHAR(50),
    INDEX idx_weather_time (observed_at),
    INDEX idx_weather_location (latitude, longitude)
);

-- ============================================================
-- Table: Accident
-- Core entity for accident incidents
-- ============================================================
CREATE TABLE IF NOT EXISTS Accident (
    accident_id INT PRIMARY KEY AUTO_INCREMENT,
    report_no VARCHAR(50) UNIQUE NOT NULL,
    occurred_at DATETIME NOT NULL,
    location_id INT,
    severity VARCHAR(20),
    collision_type VARCHAR(50),
    road_condition VARCHAR(50),
    light_condition VARCHAR(50),
    weather_id INT,
    alcohol_involved_flag BOOLEAN DEFAULT FALSE,
    response_time_minutes INT,
    estimated_damage DECIMAL(12,2),
    num_vehicles INT DEFAULT 0,
    num_injured INT DEFAULT 0,
    num_fatalities INT DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_accident_time (occurred_at),
    INDEX idx_accident_severity (severity),
    INDEX idx_accident_location (location_id),
    INDEX idx_accident_weather (weather_id)
);

-- ============================================================
-- Table: Vehicle
-- Vehicles involved in accidents
-- ============================================================
CREATE TABLE IF NOT EXISTS Vehicle (
    vehicle_id INT PRIMARY KEY AUTO_INCREMENT,
    accident_id INT NOT NULL,
    vehicle_type VARCHAR(40),
    vehicle_make VARCHAR(50),
    vehicle_model VARCHAR(50),
    vehicle_year INT,
    INDEX idx_vehicle_accident (accident_id),
    INDEX idx_vehicle_type (vehicle_type)
);

-- ============================================================
-- Table: Person
-- Individuals involved in accidents
-- ============================================================
CREATE TABLE IF NOT EXISTS Person (
    person_id INT PRIMARY KEY AUTO_INCREMENT,
    accident_id INT NOT NULL,
    role VARCHAR(30),
    age INT,
    sex VARCHAR(10),
    injury_severity VARCHAR(30),
    INDEX idx_person_accident (accident_id),
    INDEX idx_person_role (role)
);

-- ============================================================
-- Foreign Key Constraints
-- ============================================================

ALTER TABLE Accident
ADD CONSTRAINT fk_location
    FOREIGN KEY (location_id) REFERENCES Location(location_id)
    ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE Accident
ADD CONSTRAINT fk_weather
    FOREIGN KEY (weather_id) REFERENCES Weather(weather_id)
    ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE Vehicle
ADD CONSTRAINT fk_vehicle_accident
    FOREIGN KEY (accident_id) REFERENCES Accident(accident_id)
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE Person
ADD CONSTRAINT fk_person_accident
    FOREIGN KEY (accident_id) REFERENCES Accident(accident_id)
    ON DELETE CASCADE ON UPDATE CASCADE;
