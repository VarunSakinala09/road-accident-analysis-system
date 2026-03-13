-- ============================================================
-- Integrated Road Accident Analysis System
-- Sample Data Insertion Script
-- ============================================================

USE DBMS;

-- ============================================================
-- Sample Locations
-- ============================================================
INSERT INTO Location (location_id, latitude, longitude, wkt, road_name, city, district, state, postal_code) VALUES
(1, 40.7128, -74.0060, 'POINT(-74.0060 40.7128)', 'Broadway', 'New York', 'Manhattan', 'NY', '10001'),
(2, 34.0522, -118.2437, 'POINT(-118.2437 34.0522)', 'Sunset Boulevard', 'Los Angeles', 'Los Angeles', 'CA', '90028'),
(3, 41.8781, -87.6298, 'POINT(-87.6298 41.8781)', 'Michigan Avenue', 'Chicago', 'Cook', 'IL', '60601'),
(4, 29.7604, -95.3698, 'POINT(-95.3698 29.7604)', 'Westheimer Road', 'Houston', 'Harris', 'TX', '77027'),
(5, 33.4484, -112.0740, 'POINT(-112.0740 33.4484)', 'Van Buren Street', 'Phoenix', 'Maricopa', 'AZ', '85003');

-- ============================================================
-- Sample Weather Records
-- ============================================================
INSERT INTO Weather (weather_id, observed_at, latitude, longitude, temp_c, precipitation_mm, visibility_m, wind_speed_mps, weather_desc) VALUES
(1, '2024-01-15 14:00:00', 40.7128, -74.0060, 5.5, 0.0, 10000, 3.2, 'Clear'),
(2, '2024-01-15 15:30:00', 34.0522, -118.2437, 18.2, 0.0, 8000, 5.5, 'Partly Cloudy'),
(3, '2024-01-16 08:15:00', 41.8781, -87.6298, -2.1, 2.5, 5000, 8.0, 'Light Snow'),
(4, '2024-01-16 19:45:00', 29.7604, -95.3698, 12.8, 12.0, 3000, 12.5, 'Heavy Rain'),
(5, '2024-01-17 11:20:00', 33.4484, -112.0740, 22.5, 0.0, 10000, 2.1, 'Sunny');

-- ============================================================
-- Sample Accidents
-- ============================================================
INSERT INTO Accident (accident_id, report_no, occurred_at, location_id, severity, collision_type, road_condition, light_condition, weather_id, alcohol_involved_flag, response_time_minutes, estimated_damage, num_vehicles, num_injured, num_fatalities, created_at) VALUES
(1, 'RPT-2024-001', '2024-01-15 14:30:00', 1, 'Serious', 'Rear-end', 'Dry', 'Daylight', 1, FALSE, 12, 15000.00, 2, 3, 0, '2024-01-15 16:00:00'),
(2, 'RPT-2024-002', '2024-01-15 16:00:00', 2, 'Minor', 'Side-swipe', 'Dry', 'Daylight', 2, FALSE, 8, 3500.00, 2, 0, 0, '2024-01-15 17:30:00'),
(3, 'RPT-2024-003', '2024-01-16 08:30:00', 3, 'Fatal', 'Head-on', 'Icy', 'Daylight', 3, TRUE, 18, 45000.00, 2, 4, 1, '2024-01-16 10:00:00'),
(4, 'RPT-2024-004', '2024-01-16 20:00:00', 4, 'Serious', 'Multi-vehicle', 'Wet', 'Darkness', 4, FALSE, 22, 28000.00, 4, 6, 0, '2024-01-16 21:30:00'),
(5, 'RPT-2024-005', '2024-01-17 11:30:00', 5, 'Minor', 'Rear-end', 'Dry', 'Daylight', 5, FALSE, 10, 5200.00, 2, 1, 0, '2024-01-17 13:00:00');

-- ============================================================
-- Sample Vehicles
-- ============================================================
INSERT INTO Vehicle (vehicle_id, accident_id, vehicle_type, vehicle_make, vehicle_model, vehicle_year) VALUES
(1, 1, 'Sedan', 'Toyota', 'Camry', 2020),
(2, 1, 'SUV', 'Honda', 'CR-V', 2019),
(3, 2, 'Sedan', 'BMW', '3 Series', 2021),
(4, 2, 'Sedan', 'Mercedes', 'C-Class', 2020),
(5, 3, 'Truck', 'Ford', 'F-150', 2018),
(6, 3, 'Sedan', 'Chevrolet', 'Malibu', 2017),
(7, 4, 'SUV', 'Jeep', 'Grand Cherokee', 2021),
(8, 4, 'Sedan', 'Nissan', 'Altima', 2019),
(9, 4, 'Van', 'Dodge', 'Caravan', 2016),
(10, 4, 'Truck', 'GMC', 'Sierra', 2020),
(11, 5, 'Sedan', 'Hyundai', 'Sonata', 2022),
(12, 5, 'Sedan', 'Kia', 'Optima', 2021);

-- ============================================================
-- Sample Persons
-- ============================================================
INSERT INTO Person (person_id, accident_id, role, age, sex, injury_severity) VALUES
(1, 1, 'Driver', 35, 'Male', 'Serious'),
(2, 1, 'Passenger', 28, 'Female', 'Minor'),
(3, 1, 'Driver', 42, 'Female', 'Minor'),
(4, 2, 'Driver', 31, 'Male', 'None'),
(5, 2, 'Driver', 45, 'Female', 'None'),
(6, 3, 'Driver', 52, 'Male', 'Fatal'),
(7, 3, 'Passenger', 48, 'Female', 'Serious'),
(8, 3, 'Driver', 29, 'Male', 'Serious'),
(9, 3, 'Passenger', 6, 'Female', 'Minor'),
(10, 4, 'Driver', 38, 'Male', 'Serious'),
(11, 4, 'Passenger', 35, 'Female', 'Minor'),
(12, 4, 'Driver', 27, 'Male', 'Minor'),
(13, 4, 'Driver', 41, 'Female', 'Serious'),
(14, 4, 'Passenger', 15, 'Male', 'Minor'),
(15, 4, 'Driver', 33, 'Male', 'Minor'),
(16, 5, 'Driver', 26, 'Female', 'Minor'),
(17, 5, 'Driver', 55, 'Male', 'None');

-- ============================================================
-- Verification Queries
-- ============================================================

-- Count records in each table
SELECT 'Location' as table_name, COUNT(*) as record_count FROM Location
UNION ALL
SELECT 'Weather', COUNT(*) FROM Weather
UNION ALL
SELECT 'Accident', COUNT(*) FROM Accident
UNION ALL
SELECT 'Vehicle', COUNT(*) FROM Vehicle
UNION ALL
SELECT 'Person', COUNT(*) FROM Person;

-- Sample join query to verify relationships
/*
SELECT 
    a.report_no,
    a.occurred_at,
    l.city,
    l.road_name,
    w.weather_desc,
    a.severity,
    COUNT(DISTINCT v.vehicle_id) as vehicles_involved,
    COUNT(DISTINCT p.person_id) as persons_involved
FROM Accident a
JOIN Location l ON a.location_id = l.location_id
JOIN Weather w ON a.weather_id = w.weather_id
LEFT JOIN Vehicle v ON a.accident_id = v.accident_id
LEFT JOIN Person p ON a.accident_id = p.accident_id
GROUP BY a.accident_id, a.report_no, a.occurred_at, l.city, l.road_name, w.weather_desc, a.severity;
*/
