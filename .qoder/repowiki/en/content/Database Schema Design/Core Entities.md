# Core Entities

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
</cite>

## Table of Contents
1. [Introduction](#introduction)
2. [Project Structure](#project-structure)
3. [Core Components](#core-components)
4. [Architecture Overview](#architecture-overview)
5. [Detailed Component Analysis](#detailed-component-analysis)
6. [Dependency Analysis](#dependency-analysis)
7. [Performance Considerations](#performance-considerations)
8. [Troubleshooting Guide](#troubleshooting-guide)
9. [Conclusion](#conclusion)

## Introduction
This document provides a comprehensive guide to the core database entities in the Road Accident Analysis System. It focuses on the Location, Weather, Accident, Vehicle, and Person tables, detailing their field definitions, data types, constraints, and business significance. It explains primary key design choices, auto-increment strategies, field-level validation rules, and the purpose of each column, including geographic coordinates, temporal data, categorical attributes, and numerical measurements. Practical examples of table creation syntax, constraint definitions, and data type specifications are referenced from the actual codebase. Additionally, it documents audit fields such as created_at timestamps and their role in data tracking.

## Project Structure
The core schema and related artifacts are organized as follows:
- Database schema creation script defines the base tables and foreign key constraints.
- Data warehouse star schema design script defines dimensional tables and fact tables for analytics.
- Sample data script populates the base tables with realistic example data.
- ER diagram captures the entity-relationship model.
- Normalization analysis validates the schema’s adherence to 3NF.
- Concurrency control and transaction examples demonstrate validation rules and operational patterns.

```mermaid
graph TB
subgraph "Core OLTP Schema"
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Data Warehouse Schema"
DLOC["DimLocation"]
DWEA["DimWeather"]
DACC["DimAccidentType"]
DVEH["DimVehicle"]
DPER["DimPerson"]
FACT["FactAccident"]
BR1["BridgeAccidentVehicle"]
BR2["BridgeAccidentPerson"]
end
LOC --> ACC
WEA --> ACC
ACC --> VEH
ACC --> PER
ACC --> DACC
LOC --> DLOC
WEA --> DWEA
VEH --> DVEH
PER --> DPER
ACC --> FACT
VEH --> BR1
PER --> BR2
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L46-L174)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L150)

## Core Components
This section documents each core table with its fields, data types, constraints, and business significance.

- Location
  - Purpose: Stores geographical and address information for accident occurrence sites.
  - Primary key: location_id (surrogate key, auto-increment).
  - Geographic fields: latitude, longitude (DECIMAL with precision suitable for GPS), wkt (Well-Known Text for spatial indexing).
  - Address fields: road_name, city, district, state, postal_code.
  - Business significance: Enables spatial analysis, mapping, and geospatial queries.
  - Validation: Latitude and longitude are NOT NULL; indexes support coordinate and administrative queries.
  - References: Accident.location_id.

- Weather
  - Purpose: Captures meteorological conditions at the time and location of an incident.
  - Primary key: weather_id (surrogate key, auto-increment).
  - Temporal field: observed_at (DATETIME).
  - Geographic fields: latitude, longitude (DECIMAL for spatial correlation).
  - Measurements: temp_c (temperature in Celsius), precipitation_mm (precipitation in millimeters), visibility_m (visibility in meters), wind_speed_mps (wind speed in m/s).
  - Categorical: weather_desc (textual description).
  - Business significance: Supports environmental risk analysis and correlation studies.
  - Validation: observed_at is NOT NULL; indexes optimize time-based and spatial queries.
  - References: Accident.weather_id.

- Accident
  - Purpose: Central entity representing individual accident events.
  - Primary key: accident_id (surrogate key, auto-increment).
  - Unique identifier: report_no (UNIQUE, NOT NULL).
  - Temporal field: occurred_at (DATETIME).
  - Geographic linkage: location_id (FK to Location).
  - Categorical attributes: severity, collision_type, road_condition, light_condition.
  - Environmental linkage: weather_id (FK to Weather).
  - Flags and counts: alcohol_involved_flag (BOOLEAN), response_time_minutes (INT), estimated_damage (DECIMAL), num_vehicles (INT), num_injured (INT), num_fatalities (INT).
  - Audit: created_at (DATETIME with default CURRENT_TIMESTAMP).
  - Business significance: Aggregates event-level facts for reporting and analytics.
  - Validation: report_no uniqueness; default values for counts; created_at tracks ingestion time.
  - References: Vehicle.accident_id, Person.accident_id.

- Vehicle
  - Purpose: Tracks vehicles involved in accidents.
  - Primary key: vehicle_id (surrogate key, auto-increment).
  - Linkage: accident_id (NOT NULL, FK to Accident).
  - Attributes: vehicle_type, vehicle_make, vehicle_model, vehicle_year.
  - Business significance: Supports vehicle-related analytics and safety assessments.
  - Validation: Non-null accident_id enforces referential integrity.
  - References: Accident.vehicle_id (via foreign key).

- Person
  - Purpose: Records individuals involved in accidents.
  - Primary key: person_id (surrogate key, auto-increment).
  - Linkage: accident_id (NOT NULL, FK to Accident).
  - Attributes: role, age, sex, injury_severity.
  - Business significance: Enables demographic and injury analysis.
  - Validation: Non-null accident_id enforces referential integrity.
  - References: Accident.person_id (via foreign key).

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L7-L66)

## Architecture Overview
The system employs a star schema in the data warehouse for analytical reporting, while the operational layer maintains normalized OLTP tables. The relationships among core entities are illustrated below.

```mermaid
erDiagram
LOCATION ||--o{ ACCIDENT : "occurs_at"
WEATHER ||--o{ ACCIDENT : "conditions_during"
ACCIDENT ||--o{ VEHICLE : "involves"
ACCIDENT ||--o{ PERSON : "involves"
LOCATION {
int location_id PK
decimal latitude
decimal longitude
string wkt
string road_name
string city
string district
string state
string postal_code
}
WEATHER {
int weather_id PK
datetime observed_at
decimal latitude
decimal longitude
decimal temp_c
decimal precipitation_mm
int visibility_m
decimal wind_speed_mps
string weather_desc
}
ACCIDENT {
int accident_id PK
string report_no UK
datetime occurred_at
int location_id FK
string severity
string collision_type
string road_condition
string light_condition
int weather_id FK
boolean alcohol_involved_flag
int response_time_minutes
decimal estimated_damage
int num_vehicles
int num_injured
int num_fatalities
datetime created_at
}
VEHICLE {
int vehicle_id PK
int accident_id FK
string vehicle_type
string vehicle_make
string vehicle_model
int vehicle_year
}
PERSON {
int person_id PK
int accident_id FK
string role
int age
string sex
string injury_severity
}
```

**Diagram sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Detailed Component Analysis

### Location Table
- Field definitions and constraints:
  - location_id: INT PRIMARY KEY AUTO_INCREMENT
  - latitude: DECIMAL(10,6) NOT NULL
  - longitude: DECIMAL(10,6) NOT NULL
  - wkt: VARCHAR(100)
  - road_name: VARCHAR(100)
  - city: VARCHAR(50)
  - district: VARCHAR(50)
  - state: VARCHAR(50)
  - postal_code: VARCHAR(15)
  - Indexes: idx_location_coords(latitude, longitude), idx_location_city(city), idx_location_state(state)
- Business significance:
  - Provides precise geolocation and hierarchical administrative context.
  - Supports spatial queries and mapping integrations.
- Data type rationale:
  - DECIMAL(10,6) for latitude and longitude offers ~0.1mm precision suitable for GPS-grade coordinates.
  - VARCHAR sizes accommodate typical street names, city names, and postal codes.
- Validation rules:
  - Latitude and longitude are required; wkt is optional for spatial indexing.
  - Indexes optimize spatial and administrative filtering.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L27)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L16)

### Weather Table
- Field definitions and constraints:
  - weather_id: INT PRIMARY KEY AUTO_INCREMENT
  - observed_at: DATETIME NOT NULL
  - latitude: DECIMAL(10,6)
  - longitude: DECIMAL(10,6)
  - temp_c: DECIMAL(5,2)
  - precipitation_mm: DECIMAL(6,2)
  - visibility_m: INT
  - wind_speed_mps: DECIMAL(5,2)
  - weather_desc: VARCHAR(50)
  - Indexes: idx_weather_time(observed_at), idx_weather_location(latitude, longitude)
- Business significance:
  - Captures environmental conditions at the time and place of the incident.
  - Enables correlation between weather and accident severity.
- Data type rationale:
  - DECIMAL precision accommodates typical weather measurements with reasonable scale and precision.
  - INT for visibility supports integer meters; wind speed in m/s is commonly used.
- Validation rules:
  - observed_at is required; spatial fields are optional to allow flexible matching.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L33-L45)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L21-L26)

### Accident Table
- Field definitions and constraints:
  - accident_id: INT PRIMARY KEY AUTO_INCREMENT
  - report_no: VARCHAR(50) UNIQUE NOT NULL
  - occurred_at: DATETIME NOT NULL
  - location_id: INT (FK to Location)
  - severity: VARCHAR(20)
  - collision_type: VARCHAR(50)
  - road_condition: VARCHAR(50)
  - light_condition: VARCHAR(50)
  - weather_id: INT (FK to Weather)
  - alcohol_involved_flag: BOOLEAN DEFAULT FALSE
  - response_time_minutes: INT
  - estimated_damage: DECIMAL(12,2)
  - num_vehicles: INT DEFAULT 0
  - num_injured: INT DEFAULT 0
  - num_fatalities: INT DEFAULT 0
  - created_at: DATETIME DEFAULT CURRENT_TIMESTAMP
  - Indexes: idx_accident_time(occurred_at), idx_accident_severity(severity), idx_accident_location(location_id), idx_accident_weather(weather_id)
- Business significance:
  - Central event record aggregating temporal, environmental, and impact metrics.
  - Supports operational dashboards and regulatory reporting.
- Data type rationale:
  - DECIMAL for monetary values ensures precise financial calculations.
  - INT for counts and durations simplifies aggregation and reporting.
- Validation rules:
  - report_no uniqueness prevents duplicate reporting identifiers.
  - Default values for counts ensure consistent baseline states.
  - created_at enables audit and ETL tracking.
- Foreign keys:
  - location_id links to Location; weather_id links to Weather.
  - ON DELETE SET NULL allows soft deletion of locations/weather; ON UPDATE CASCADE propagates changes.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L31-L36)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

### Vehicle Table
- Field definitions and constraints:
  - vehicle_id: INT PRIMARY KEY AUTO_INCREMENT
  - accident_id: INT NOT NULL (FK to Accident)
  - vehicle_type: VARCHAR(40)
  - vehicle_make: VARCHAR(50)
  - vehicle_model: VARCHAR(50)
  - vehicle_year: INT
  - Indexes: idx_vehicle_accident(accident_id), idx_vehicle_type(vehicle_type)
- Business significance:
  - Tracks vehicle characteristics for each accident.
  - Supports fleet safety and insurance analytics.
- Validation rules:
  - Non-null accident_id ensures referential integrity.
  - Indexes optimize joins and type-based queries.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L78-L87)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L41-L53)

### Person Table
- Field definitions and constraints:
  - person_id: INT PRIMARY KEY AUTO_INCREMENT
  - accident_id: INT NOT NULL (FK to Accident)
  - role: VARCHAR(30)
  - age: INT
  - sex: VARCHAR(10)
  - injury_severity: VARCHAR(30)
  - Indexes: idx_person_accident(accident_id), idx_person_role(role)
- Business significance:
  - Captures demographics and injury outcomes for each participant.
  - Enables population health and safety trend analysis.
- Validation rules:
  - Non-null accident_id ensures referential integrity.
  - Indexes optimize role-based and demographic queries.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L93-L102)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L58-L75)

### Audit Fields and Data Tracking
- created_at (Accident): DATETIME DEFAULT CURRENT_TIMESTAMP
  - Purpose: Tracks when the record was ingested into the system.
  - Role: Supports ETL monitoring, data freshness checks, and audit trails.
  - Usage: Sample data demonstrates explicit created_at values for historical records.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L67-L67)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L31-L36)

### Practical Examples and Constraint Definitions
- Table creation syntax and constraints:
  - Location, Weather, Accident, Vehicle, Person creation statements define primary keys, auto-increment, NOT NULL, UNIQUE, and DEFAULT clauses.
  - Foreign key constraints link Accident to Location and Weather; Vehicle and Person to Accident with cascading updates and deletes.
- Indexes:
  - Spatial and categorical indexes improve query performance for common filters and joins.
- Sample data insertion:
  - Populates each table with realistic values, validating constraints such as report_no uniqueness and foreign key relationships.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)

## Dependency Analysis
The core entities form a star-like structure centered on Accident, with Location and Weather as dimension-like entities. Vehicle and Person represent many-to-one relationships with Accident.

```mermaid
graph LR
ACC["Accident"] --> |FK| LOC["Location"]
ACC --> |FK| WEA["Weather"]
ACC --> |1..*| VEH["Vehicle"]
ACC --> |1..*| PER["Person"]
subgraph "DW Mapping"
DLOC["DimLocation"]
DWEA["DimWeather"]
DACC["DimAccidentType"]
DVEH["DimVehicle"]
DPER["DimPerson"]
FACT["FactAccident"]
BR1["BridgeAccidentVehicle"]
BR2["BridgeAccidentPerson"]
end
ACC --> DACC
LOC --> DLOC
WEA --> DWEA
VEH --> DVEH
PER --> DPER
ACC --> FACT
VEH --> BR1
PER --> BR2
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L46-L174)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

## Performance Considerations
- Indexing strategy:
  - Spatial indexes on Location.latitude/longitude and Weather.latitude/longitude accelerate proximity queries.
  - Time-based indexes on Accident.occurred_at and Weather.observed_at support temporal analytics.
  - Category indexes on Accident.severity and categorical fields improve filtering performance.
- Denormalization trade-offs:
  - Summary counts (num_vehicles, num_injured, num_fatalities) in Accident balance normalization with query performance; documented as intentional denormalization.
- Data warehouse optimization:
  - Star schema with dimensional tables and bridge tables reduces redundancy and improves analytical query performance.
- Concurrency control:
  - Optimistic locking with a version column and stored procedures minimizes contention for high-concurrency scenarios.
  - Consistent lock ordering and timeouts prevent deadlocks and reduce lock waits.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L117-L119)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L35-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L216-L221)

## Troubleshooting Guide
Common issues and resolutions:
- Violation of report_no uniqueness:
  - Symptom: Insert/update fails due to duplicate report_no.
  - Resolution: Ensure unique report numbers; consider using a sequence or UUID generator if needed.
- Foreign key constraint failures:
  - Symptom: Insert/update fails linking to Location or Weather.
  - Resolution: Verify referenced IDs exist; note ON DELETE SET NULL behavior for optional links.
- Transaction validation failures:
  - Example: Attempting to set severity to Fatal without at least one fatality triggers a rollback.
  - Resolution: Enforce business rules in stored procedures or application layer before updates.
- Concurrency conflicts:
  - Symptom: Optimistic update signals that the record was modified by another transaction.
  - Resolution: Retry logic with incremented version; ensure consistent lock ordering if using pessimistic locking.
- Deadlock prevention:
  - Symptom: Transactions block indefinitely.
  - Resolution: Apply consistent lock ordering and set appropriate lock wait timeouts.

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L205-L212)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The core entities in the Road Accident Analysis System are designed with clarity, scalability, and analytical readiness in mind. Surrogate keys, auto-increment strategies, and foreign keys ensure referential integrity. Carefully chosen data types and indexes support both operational and analytical workloads. Audit fields like created_at provide essential tracking capabilities. The star schema in the data warehouse complements the OLTP design for robust reporting and insights. Adhering to normalization principles while acknowledging pragmatic denormalizations yields a balanced, maintainable system.