# Core Components

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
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
This document describes the core system components of the Integrated Road Accident Analysis System, focusing on:
- The operational database schema (OLTP) with entities: Location, Weather, Accident, Vehicle, and Person
- The data warehouse (DW) star schema with dimensional tables (DimDate, DimTime, DimLocation, DimWeather, DimVehicle, DimPerson, DimAccidentType), the fact table (FactAccident), bridge tables (BridgeAccidentVehicle, BridgeAccidentPerson), and aggregate tables (AggAccidentMonthly, AggAccidentDaily)
- Relationships, primary keys, foreign keys, constraints, and ETL procedures
- Roles and interactions supporting both operational and analytical workflows

## Project Structure
The repository organizes components by purpose:
- Operational database schema and constraints
- ER diagram model
- Data warehouse star schema and ETL procedures
- Sample data for verification
- Concurrency control and transaction examples
- Normalization analysis

```mermaid
graph TB
subgraph "Operational Database (OLTP)"
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Data Warehouse (DW)"
DDATE["DimDate"]
DTIME["DimTime"]
DLOC["DimLocation"]
DWEA["DimWeather"]
DVEH["DimVehicle"]
DPER["DimPerson"]
DAT["DimAccidentType"]
FACT["FactAccident"]
BRV["BridgeAccidentVehicle"]
BRP["BridgeAccidentPerson"]
AGGM["AggAccidentMonthly"]
AGGD["AggAccidentDaily"]
end
ACC --> LOC
ACC --> WEA
ACC --> VEH
ACC --> PER
FACT --> DDATE
FACT --> DTIME
FACT --> DLOC
FACT --> DWEA
FACT --> DAT
FACT --> BRV
FACT --> BRP
AGGM --> FACT
AGGD --> FACT
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
This section documents the operational and dimensional schemas, their relationships, and ETL mechanisms.

- Operational Entities (OLTP)
  - Location: Geographical coordinates, address, and spatial metadata
  - Weather: Meteorological observations linked to time and coordinates
  - Accident: Incident record with severity, collision type, road/light conditions, weather linkage, and counts
  - Vehicle: Vehicles involved in accidents
  - Person: Individuals involved with roles and injury severity

- Dimensional Tables (DW)
  - DimDate: Calendar and fiscal attributes keyed by date_key (YYYYMMDD)
  - DimTime: Time attributes keyed by time_key (HHMMSS)
  - DimLocation: Location with derived region and traffic density, keyed by location_key
  - DimWeather: Weather categories and descriptors keyed by weather_key
  - DimVehicle: Vehicle attributes and derived categories keyed by vehicle_key
  - DimPerson: Demographics and injury severity keyed by person_key
  - DimAccidentType: Classification of accidents keyed by accident_type_key

- Fact Table (DW)
  - FactAccident: Fact table with foreign keys to dimensions, degenerate dimension (report_no), measures (counts and monetary), calculated metrics, and metadata

- Bridge Tables (DW)
  - BridgeAccidentVehicle: Many-to-many between accidents and vehicles
  - BridgeAccidentPerson: Many-to-many between accidents and persons

- Aggregate Tables (DW)
  - AggAccidentMonthly: Monthly summaries by location and accident type
  - AggAccidentDaily: Daily summaries by location

- ETL and Utilities
  - Stored procedures to populate DimDate and DimTime
  - Stored procedure to load FactAccident from OLTP
  - Indexes on FactAccident for performance
  - Sample queries for analytics

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L218-L321)

## Architecture Overview
The system follows an OLTP-to-DW ETL pipeline:
- OLTP captures real-time incident data
- DW stores historical analytics-ready facts and dimensions
- ETL procedures transform and load data into the star schema
- Bridge tables resolve many-to-many relationships
- Aggregate tables accelerate common analytical queries

```mermaid
sequenceDiagram
participant OLTP as "OLTP : Accident"
participant ETL as "ETL Procedure"
participant DW as "DW : FactAccident"
participant DIM as "DW : Dimensions"
OLTP->>ETL : "Source data (Accident, Vehicle, Person)"
ETL->>DIM : "Populate DimDate/DimTime/DimLocation/DimWeather/DimAccidentType"
ETL->>DW : "Insert FactAccident with FKs and measures"
DW-->>ETL : "Load complete"
ETL-->>DW : "Build bridge tables (optional)"
DW-->>DW : "Generate aggregates (optional)"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)

## Detailed Component Analysis

### Operational Database Schema (OLTP)

- Location
  - Purpose: Store geographical coordinates, address, and spatial metadata
  - Primary key: location_id
  - Indexes: coords, city, state
  - Constraints: None

- Weather
  - Purpose: Store meteorological observations linked to time and coordinates
  - Primary key: weather_id
  - Indexes: observed_at, location
  - Constraints: None

- Accident
  - Purpose: Core incident record with severity, collision type, road/light conditions, weather linkage, and counts
  - Primary key: accident_id
  - Unique: report_no
  - Indexes: occurred_at, severity, location_id, weather_id
  - Foreign keys: location_id (ON DELETE SET NULL), weather_id (ON DELETE SET NULL)
  - Notes: num_vehicles, num_injured, num_fatalities are denormalized for performance

- Vehicle
  - Purpose: Vehicles involved in accidents
  - Primary key: vehicle_id
  - Indexes: accident_id, vehicle_type
  - Foreign key: accident_id (ON DELETE CASCADE)

- Person
  - Purpose: Individuals involved with roles and injury severity
  - Primary key: person_id
  - Indexes: accident_id, role
  - Foreign key: accident_id (ON DELETE CASCADE)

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
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

### Data Warehouse Star Schema (DW)

- Dimension Tables
  - DimDate: Calendar attributes keyed by date_key (YYYYMMDD)
  - DimTime: Time attributes keyed by time_key (HHMMSS)
  - DimLocation: Location with derived region and traffic density, keyed by location_key
  - DimWeather: Weather categories and descriptors keyed by weather_key
  - DimVehicle: Vehicle attributes and derived categories keyed by vehicle_key
  - DimPerson: Demographics and injury severity keyed by person_key
  - DimAccidentType: Classification of accidents keyed by accident_type_key

- Fact Table
  - FactAccident: Fact table with foreign keys to dimensions, degenerate dimension (report_no), measures (counts and monetary), calculated metrics, and metadata
  - Primary key: accident_key
  - Foreign keys: date_key, time_key, location_key, weather_key, accident_type_key

- Bridge Tables
  - BridgeAccidentVehicle: Many-to-many between accidents and vehicles
  - BridgeAccidentPerson: Many-to-many between accidents and persons

- Aggregate Tables
  - AggAccidentMonthly: Monthly summaries by location and accident type
  - AggAccidentDaily: Daily summaries by location

- ETL Procedures
  - PopulateDimDate(start_date, end_date): Builds calendar dimension
  - PopulateDimTime(): Builds time dimension
  - LoadFactAccidents(): Loads FactAccident from OLTP with joins to dimensions

- Indexes
  - Indexes on FactAccident for date_key, location_key, weather_key, accident_type_key

```mermaid
classDiagram
class DimDate {
+int date_key PK
+date full_date
+tinyint day_of_week
+varchar day_name
+tinyint day_of_month
+smallint day_of_year
+tinyint week_of_year
+tinyint month_number
+varchar month_name
+tinyint quarter
+smallint year_number
+tinyint fiscal_quarter
+boolean is_weekend
+boolean is_holiday
+varchar holiday_name
}
class DimTime {
+int time_key PK
+time full_time
+tinyint hour
+tinyint minute
+tinyint second
+char am_pm
+varchar time_of_day
+boolean is_rush_hour
}
class DimLocation {
+int location_key PK
+int location_id
+decimal latitude
+decimal longitude
+varchar wkt
+varchar road_name
+varchar city
+varchar district
+varchar state
+varchar postal_code
+varchar region
+varchar traffic_density_rating
+date effective_date
+date expiration_date
+boolean is_current
}
class DimWeather {
+int weather_key PK
+int weather_id
+varchar temp_range
+varchar precipitation_level
+varchar visibility_level
+varchar wind_level
+varchar weather_category
+varchar weather_desc
}
class DimVehicle {
+int vehicle_key PK
+int vehicle_id
+varchar vehicle_type
+varchar vehicle_make
+varchar vehicle_model
+int vehicle_year
+varchar vehicle_age_category
+varchar vehicle_category
}
class DimPerson {
+int person_key PK
+int person_id
+varchar role
+int age
+varchar age_group
+varchar sex
+varchar injury_severity
}
class DimAccidentType {
+int accident_type_key PK
+varchar severity
+varchar collision_type
+varchar road_condition
+varchar light_condition
+boolean alcohol_involved
+varchar accident_category
}
class FactAccident {
+int accident_key PK
+int date_key FK
+int time_key FK
+int location_key FK
+int weather_key FK
+int accident_type_key FK
+varchar report_no
+int response_time_minutes
+decimal estimated_damage
+int num_vehicles_involved
+int num_persons_involved
+int num_injured
+int num_fatalities
+int severity_score
+decimal economic_impact_score
+datetime etl_timestamp
+varchar source_system
}
class BridgeAccidentVehicle {
+int accident_key PK
+int vehicle_key PK
+int vehicle_count
}
class BridgeAccidentPerson {
+int accident_key PK
+int person_key PK
+int person_count
}
class AggAccidentMonthly {
+int year_month PK
+int location_key PK
+int accident_type_key PK
+int total_accidents
+int total_injured
+int total_fatalities
+decimal total_damage
+decimal avg_response_time
}
class AggAccidentDaily {
+int date_key PK
+int location_key PK
+int accident_count
+int injured_count
+int fatality_count
+int vehicle_count
}
FactAccident --> DimDate : "FK"
FactAccident --> DimTime : "FK"
FactAccident --> DimLocation : "FK"
FactAccident --> DimWeather : "FK"
FactAccident --> DimAccidentType : "FK"
BridgeAccidentVehicle --> FactAccident : "FK"
BridgeAccidentVehicle --> DimVehicle : "FK"
BridgeAccidentPerson --> FactAccident : "FK"
BridgeAccidentPerson --> DimPerson : "FK"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

### ETL and Data Loading

- PopulateDimDate(start_date, end_date): Iterates over a date range and inserts calendar attributes into DimDate
- PopulateDimTime(): Iterates over minutes in a day and inserts time attributes into DimTime
- LoadFactAccidents(): Selects from OLTP Accident and left joins with DW dimensions to insert into FactAccident; includes counts derived from Vehicle and Person

```mermaid
sequenceDiagram
participant SRC as "OLTP : Accident"
participant DIM as "DW : DimLocation, DimWeather, DimAccidentType"
participant PROC as "LoadFactAccidents()"
participant FCT as "DW : FactAccident"
SRC->>PROC : "Rows from Accident"
PROC->>DIM : "Join DimLocation (is_current)"
PROC->>DIM : "Join DimWeather"
PROC->>DIM : "Join DimAccidentType"
PROC->>FCT : "Insert FactAccident with FKs and measures"
FCT-->>PROC : "Success"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L218-L321)

### Relationships, Keys, and Constraints

- OLTP Relationships
  - Accident.location_id -> Location.location_id (ON DELETE SET NULL)
  - Accident.weather_id -> Weather.weather_id (ON DELETE SET NULL)
  - Vehicle.accident_id -> Accident.accident_id (ON DELETE CASCADE)
  - Person.accident_id -> Accident.accident_id (ON DELETE CASCADE)

- DW Relationships
  - FactAccident.date_key -> DimDate.date_key
  - FactAccident.time_key -> DimTime.time_key
  - FactAccident.location_key -> DimLocation.location_key
  - FactAccident.weather_key -> DimWeather.weather_key
  - FactAccident.accident_type_key -> DimAccidentType.accident_type_key
  - BridgeAccidentVehicle: composite PK(accident_key, vehicle_key), FKs to FactAccident and DimVehicle
  - BridgeAccidentPerson: composite PK(accident_key, person_key), FKs to FactAccident and DimPerson

- Constraints and Indexes
  - FactAccident FKs enforce referential integrity
  - FactAccident indexes improve query performance
  - Unique index on Accident.report_no prevents duplicates

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L144-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)

### Data Validation and Sample Data

- Sample data script inserts representative records for Location, Weather, Accident, Vehicle, and Person
- Verification queries demonstrate counts and joins across entities

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)

## Dependency Analysis

```mermaid
graph LR
ACC["Accident (OLTP)"] --> LOC["Location (OLTP)"]
ACC --> WEA["Weather (OLTP)"]
ACC --> VEH["Vehicle (OLTP)"]
ACC --> PER["Person (OLTP)"]
ACC --> FACT["FactAccident (DW)"]
FACT --> DDATE["DimDate (DW)"]
FACT --> DTIME["DimTime (DW)"]
FACT --> DLOC["DimLocation (DW)"]
FACT --> DWEA["DimWeather (DW)"]
FACT --> DAT["DimAccidentType (DW)"]
FACT --> BRV["BridgeAccidentVehicle (DW)"]
FACT --> BRP["BridgeAccidentPerson (DW)"]
AGGM["AggAccidentMonthly (DW)"] --> FACT
AGGD["AggAccidentDaily (DW)"] --> FACT
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

## Performance Considerations
- Indexes on FactAccident date_key, location_key, weather_key, and accident_type_key improve analytical query performance
- Denormalized summary fields in Accident (num_vehicles, num_injured, num_fatalities) reduce joins for operational reporting
- ETL procedures populate dimensions once and reuse keys for fast fact loading
- Aggregate tables precompute common summaries for monthly and daily views

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Concurrency control
  - Pessimistic locking: SELECT ... FOR UPDATE and SELECT ... FOR SHARE to coordinate access
  - Optimistic locking: version column with stored procedure to detect conflicts
  - Table-level locks for bulk operations
  - Consistent lock ordering to prevent deadlocks
  - Isolation level tuning for different use cases
  - Gap locking prevention via unique indexes

- Transaction examples
  - RegisterAccident: Atomic creation of Location, Weather, and Accident
  - AddVehicleToAccident: Atomic vehicle insertion and counter update
  - AddPersonToAccident: Atomic person insertion and injury counters
  - DeleteAccident: Cascade removal with controlled rollback
  - UpdateAccidentSeverity: Savepoint-based partial rollback with validation
  - BatchImportVehicles: Batch insert with error handling

- Monitoring
  - Queries to inspect current locks and waiting transactions
  - Best practices for minimizing lock contention and avoiding deadlocks

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L279)

## Conclusion
The Integrated Road Accident Analysis System combines a normalized OLTP schema for operational integrity with a dimensional DW for efficient analytics. The star schema design, supported by ETL procedures, bridge tables, and aggregate tables, enables robust reporting and trend analysis. Concurrency control and transaction examples ensure reliable data operations under load. Together, these components deliver a scalable foundation for both operational and analytical workflows.