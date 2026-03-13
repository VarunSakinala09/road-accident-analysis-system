# Data Warehouse Implementation

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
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
10. [Appendices](#appendices)

## Introduction
This document provides comprehensive data model documentation for the Road Accident Analysis System data warehouse implementation. It details the star schema design centered around the FactAccident fact table and supporting dimension tables for time, location, weather, and categorical attributes. It explains dimensional modeling approaches, many-to-many bridging via dedicated tables, ETL procedures from operational tables to dimensional tables, aggregate table strategies for performance, and practical examples of creation, population, and analytical query patterns. It also covers concurrency control, indexing, and operational maintenance considerations for the analytical layer.

## Project Structure
The repository organizes the data warehouse and operational schema across several focused files:
- Operational schema and sample data for the OLTP layer
- Star schema design for the data warehouse
- ER diagram documentation
- Concurrency control and transaction examples
- Normalization analysis

```mermaid
graph TB
subgraph "Operational Layer (DBMS)"
OLTP_Location["Location"]
OLTP_Weather["Weather"]
OLTP_Accident["Accident"]
OLTP_Vehicle["Vehicle"]
OLTP_Person["Person"]
end
subgraph "Data Warehouse (DBMS_DW)"
DW_DimDate["DimDate"]
DW_DimTime["DimTime"]
DW_DimLocation["DimLocation"]
DW_DimWeather["DimWeather"]
DW_DimVehicle["DimVehicle"]
DW_DimPerson["DimPerson"]
DW_DimAccidentType["DimAccidentType"]
DW_FactAccident["FactAccident"]
DW_BridgeAV["BridgeAccidentVehicle"]
DW_BridgeAP["BridgeAccidentPerson"]
DW_AggMonthly["AggAccidentMonthly"]
DW_AggDaily["AggAccidentDaily"]
end
OLTP_Accident --> DW_FactAccident
OLTP_Location --> DW_DimLocation
OLTP_Weather --> DW_DimWeather
OLTP_Vehicle --> DW_DimVehicle
OLTP_Person --> DW_DimPerson
DW_FactAccident --> DW_DimDate
DW_FactAccident --> DW_DimTime
DW_FactAccident --> DW_DimLocation
DW_FactAccident --> DW_DimWeather
DW_FactAccident --> DW_DimAccidentType
DW_FactAccident --> DW_BridgeAV
DW_FactAccident --> DW_BridgeAP
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L16-L373)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
This section documents the star schema’s core building blocks: dimension tables, the central fact table, bridge tables for many-to-many relationships, and aggregate tables for performance.

- Dimension tables
  - DimDate: Calendar and fiscal attributes keyed by YYYYMMDD
  - DimTime: Time-of-day attributes keyed by HHMMSS
  - DimLocation: Geographic and administrative attributes with SCD Type 2 support (effective/expiration dates and is_current flag)
  - DimWeather: Meteorological categories and descriptors
  - DimVehicle: Vehicle characteristics and derived categories
  - DimPerson: Individual roles, demographics, and injury severity
  - DimAccidentType: Categorical classification of severity, collision type, road/light conditions, and alcohol involvement

- Fact table
  - FactAccident: Central fact table with foreign keys to dimensions, degenerate dimension (report number), and measures (response time, damage, counts, and calculated metrics). Includes metadata for ETL provenance.

- Bridge tables
  - BridgeAccidentVehicle: Links accidents to vehicles (many-to-many)
  - BridgeAccidentPerson: Links accidents to persons (many-to-many)

- Aggregate tables
  - AggAccidentMonthly: Monthly summaries by location and accident type
  - AggAccidentDaily: Daily summaries by location

- Indexes
  - Fact table indexes on date_key, location_key, weather_key, and accident_type_key to accelerate joins and filtering

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L16-L373)

## Architecture Overview
The data warehouse follows a classic star schema with a central fact table and surrounding dimension tables. The ETL process extracts from operational tables, transforms data into dimensional form, and loads into the data warehouse. Aggregates accelerate common analytical queries.

```mermaid
sequenceDiagram
participant OLTP as "Operational Tables<br/>DBMS"
participant ETL as "ETL Stored Procedure<br/>LoadFactAccidents"
participant DW as "Data Warehouse<br/>DBMS_DW"
participant DIM as "Dimension Tables"
participant FACT as "FactAccident"
participant BR as "Bridge Tables"
participant AGG as "Aggregate Tables"
OLTP->>ETL : "Operational data (Accident, Location, Weather, Vehicle, Person)"
ETL->>DIM : "Lookup or derive dimension keys"
ETL->>FACT : "Insert fact records with keys and measures"
ETL->>BR : "Populate bridge tables for many-to-many relationships"
ETL->>AGG : "Update aggregate tables (monthly/daily)"
DW-->>DW : "Indexes and constraints enforced"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

## Detailed Component Analysis

### Dimension Tables

#### DimDate
- Purpose: Calendar and fiscal attributes for time-based analytics
- Key: date_key (YYYYMMDD)
- Attributes: full_date, day_of_week, day_name, day_of_month, day_of_year, week_of_year, month_number, month_name, quarter, year_number, fiscal_quarter, is_weekend, is_holiday, holiday_name
- Usage: Join with FactAccident on date_key for trend analysis

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L16-L32)

#### DimTime
- Purpose: Time-of-day categorization for temporal analysis
- Key: time_key (HHMMSS)
- Attributes: full_time, hour, minute, second, am_pm, time_of_day, is_rush_hour
- Usage: Join with FactAccident on time_key for time-based insights

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L35-L44)

#### DimLocation
- Purpose: Geographic and administrative context
- Key: location_key (auto-increment), location_id (surrogate to OLTP)
- Attributes: coordinates, WKT, road_name, city, district, state, postal_code, region, traffic_density_rating, effective_date, expiration_date, is_current
- Usage: SCD Type 2 enables historical analysis; join with FactAccident on location_key

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L47-L63)

#### DimWeather
- Purpose: Weather conditions and derived categories
- Key: weather_key (auto-increment), weather_id (surrogate to OLTP)
- Attributes: temp_range, precipitation_level, visibility_level, wind_level, weather_category, weather_desc
- Usage: Join with FactAccident on weather_key

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L66-L75)

#### DimVehicle
- Purpose: Vehicle characteristics and derived categories
- Key: vehicle_key (auto-increment), vehicle_id (surrogate to OLTP)
- Attributes: vehicle_type, vehicle_make, vehicle_model, vehicle_year, vehicle_age_category, vehicle_category
- Usage: BridgeAccidentVehicle links to FactAccident

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L78-L87)

#### DimPerson
- Purpose: Person roles, demographics, and injury severity
- Key: person_key (auto-increment), person_id (surrogate to OLTP)
- Attributes: role, age, age_group, sex, injury_severity
- Usage: BridgeAccidentPerson links to FactAccident

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L90-L98)

#### DimAccidentType
- Purpose: Categorical classification of accidents
- Attributes: severity, collision_type, road_condition, light_condition, alcohol_involved, accident_category
- Usage: Join with FactAccident on accident_type_key

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L101-L109)

### Fact Table: FactAccident
- Purpose: Central fact table capturing incident-level facts and measures
- Keys: date_key, time_key, location_key, weather_key, accident_type_key
- Degenerate dimension: report_no
- Measures: response_time_minutes, estimated_damage, num_vehicles_involved, num_persons_involved, num_injured, num_fatalities
- Calculated measures: severity_score, economic_impact_score
- Metadata: etl_timestamp, source_system
- Constraints: foreign keys to all dimension tables

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

### Bridge Tables for Many-to-Many Relationships
- BridgeAccidentVehicle: Links FactAccident to DimVehicle; includes vehicle_count
- BridgeAccidentPerson: Links FactAccident to DimPerson; includes person_count
- Composite primary keys ensure unique associations

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)

### Aggregate Tables for Performance
- AggAccidentMonthly: Summarizes by year_month, location_key, accident_type_key with totals and averages
- AggAccidentDaily: Summarizes by date_key and location_key with counts and totals
- Designed to accelerate common analytical queries and reduce runtime joins

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L181-L206)

### ETL Process from Operational Tables to Dimensional Tables
- PopulateDimDate: Generates DimDate entries for a date range using a stored procedure
- PopulateDimTime: Generates DimTime entries for all minutes in a day
- LoadFactAccidents: Extracts from operational tables, joins with current DimLocation, derives DimWeather and DimAccidentType keys, and inserts into FactAccident
- Indexes on FactAccident improve join performance

```mermaid
sequenceDiagram
participant Proc as "Stored Procedure"
participant OLTP as "DBMS.Operational"
participant DW as "DBMS_DW.Dimensional"
Proc->>Proc : "Generate DimDate entries"
Proc->>Proc : "Generate DimTime entries"
Proc->>OLTP : "Select recent Accident records"
OLTP-->>Proc : "Accident, Location, Weather, Vehicle, Person"
Proc->>DW : "Lookup or derive dimension keys"
Proc->>DW : "Insert FactAccident rows"
Proc->>DW : "Insert BridgeAccidentVehicle/PBridgeAccidentPerson rows"
Proc->>DW : "Update AggAccidentMonthly/Daily"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L320)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L320)

### Practical Examples

#### Dimension Table Creation
- Create DimDate and DimTime using the provided stored procedures
- Create DimLocation, DimWeather, DimVehicle, DimPerson, DimAccidentType with appropriate keys and attributes

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L16-L109)

#### Fact Table Population
- Use LoadFactAccidents to populate FactAccident from operational tables
- Ensure DimLocation is_current is TRUE when joining

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

#### Analytical Query Patterns
- Trend analysis by month using DimDate
- Weather impact analysis using DimWeather
- Hotspot analysis by location using DimLocation
- Time-based analysis using DimTime

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L372)

## Dependency Analysis
The star schema enforces referential integrity through foreign keys. The ER diagram illustrates many-to-one relationships from entities to Accident, and many-to-many relationships bridged by Vehicle and Person.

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

## Performance Considerations
- Indexes on FactAccident: date_key, location_key, weather_key, accident_type_key
- Denormalized summary fields in operational tables (num_vehicles, num_injured, num_fatalities) improve query performance at the cost of controlled redundancy
- Aggregate tables (AggAccidentMonthly, AggAccidentDaily) accelerate common analytical queries
- Stored procedures for dimension population ensure deterministic coverage and reduce duplication

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L181-L206)

## Troubleshooting Guide
- Concurrency control
  - Pessimistic locking: SELECT ... FOR UPDATE and SELECT ... FOR SHARE for consistency during reporting
  - Optimistic locking: Version column with stored procedure to detect conflicts and signal retries
  - Table-level locks: READ/WRITE locks for bulk operations
  - Deadlock prevention: Consistent lock ordering across tables
  - Isolation levels: Demonstrate READ COMMITTED, REPEATABLE READ, SERIALIZABLE behaviors
  - Monitoring: Query information_schema for lock waits and lock status

- Transaction examples
  - RegisterAccident: Complete atomic insertion across Location, Weather, and Accident
  - AddVehicleToAccident: Atomic update of Vehicle and Accident counters
  - AddPersonToAccident: Atomic update of Person and Injury counters
  - DeleteAccident: Cascade deletion with transaction safety
  - UpdateAccidentSeverity: SAVEPOINT usage for partial rollback
  - BatchImportVehicles: Continue-on-error handling pattern

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L263)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L279)

## Conclusion
The Road Accident Analysis System employs a robust star schema with carefully designed dimensions, a central fact table, bridge tables for many-to-many relationships, and aggregate tables for performance. The ETL procedures transform operational data into dimensional form, enabling efficient analytical queries. Concurrency control and transaction examples ensure data integrity and operational reliability. Together, these components support scalable, maintainable, and high-performance analytics.

## Appendices

### Operational Schema Overview
- Location, Weather, Accident, Vehicle, Person tables with primary keys, indexes, and foreign key constraints
- ER relationships define the foundation for dimensional modeling

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

### Sample Data
- Representative inserts for Location, Weather, Accident, Vehicle, and Person
- Verification queries demonstrate relationships and counts

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L109)

### Normalization Analysis
- Full verification of 1NF, 2NF, and 3NF compliance
- Notes on intentional denormalization for performance and recommendations for future enhancements

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L12-L176)