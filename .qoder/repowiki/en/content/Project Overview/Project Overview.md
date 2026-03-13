# Project Overview

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [normalization_analysis.md](file://road-accident-analysis/database/norm/normalization_analysis.md)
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
10. [Appendices](#appendices)

## Introduction
The Integrated Road Accident Analysis System is a dual-layer database solution designed to support both operational transaction processing (OLTP) and analytical reporting (OLAP). The OLTP layer captures real-time incident data with strong consistency and ACID guarantees, while the OLAP layer transforms this data into a dimensional star schema for efficient analytics, trend analysis, and reporting. This architecture enables law enforcement, emergency responders, and policy analysts to quickly report incidents and perform deep analysis on accident patterns, contributing to safer roads and informed decision-making.

## Project Structure
The repository organizes the system into distinct areas:
- Operational OLTP schema: core entities and relationships for live incident capture
- Data warehouse star schema: dimensional model for analytics and reporting
- Supporting utilities: concurrency control, transactions, normalization analysis, ER diagrams, and sample data

```mermaid
graph TB
subgraph "Operational OLTP Layer"
OLTP_DB["DBMS (OLTP)"]
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
OLTP_DB --> LOC
OLTP_DB --> WEA
OLTP_DB --> ACC
ACC --> VEH
ACC --> PER
end
subgraph "Data Warehouse Layer"
DW_DB["DBMS_DW (OLAP)"]
DIM_DATE["DimDate"]
DIM_TIME["DimTime"]
DIM_LOC["DimLocation"]
DIM_WEATHER["DimWeather"]
DIM_VEH["DimVehicle"]
DIM_PER["DimPerson"]
DIM_TYPE["DimAccidentType"]
FACT["FactAccident"]
BRIDGE_A_V["BridgeAccidentVehicle"]
BRIDGE_A_P["BridgeAccidentPerson"]
AGG_MONTH["AggAccidentMonthly"]
AGG_DAILY["AggAccidentDaily"]
DW_DB --> DIM_DATE
DW_DB --> DIM_TIME
DW_DB --> DIM_LOC
DW_DB --> DIM_WEATHER
DW_DB --> DIM_VEH
DW_DB --> DIM_PER
DW_DB --> DIM_TYPE
DW_DB --> FACT
DW_DB --> BRIDGE_A_V
DW_DB --> BRIDGE_A_P
DW_DB --> AGG_MONTH
DW_DB --> AGG_DAILY
end
OLTP_DB -. ETL .-> DW_DB
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
- Operational OLTP Entities:
  - Location: stores geographic coordinates and address metadata
  - Weather: captures meteorological conditions at the time of the incident
  - Accident: central event record with severity, collision type, and counts
  - Vehicle: individuals vehicles involved in an accident
  - Person: people involved in an accident with roles and injury severity
- Data Warehouse Dimensions and Fact:
  - Dimension tables: DimDate, DimTime, DimLocation, DimWeather, DimVehicle, DimPerson, DimAccidentType
  - FactAccident: central fact table with foreign keys to dimensions and measures
  - Bridge tables: BridgeAccidentVehicle and BridgeAccidentPerson for many-to-many relationships
  - Aggregate tables: AggAccidentMonthly and AggAccidentDaily for precomputed summaries

Key design principles:
- Surrogate keys in OLTP and dimensional models for stability and performance
- Foreign keys enforce referential integrity
- Indexes optimize OLTP write/read performance and OLAP query performance
- ETL procedures move summarized data from OLTP to DW

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L373)

## Architecture Overview
The system follows a dual-layer architecture:
- OLTP Layer (DBMS): Real-time ingestion of incident data with strict consistency and transactional integrity
- OLAP Layer (DBMS_DW): Star schema data warehouse optimized for analytical queries and reporting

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

How OLTP and OLAP work together:
- OLTP captures raw incident events with full detail
- ETL procedures extract, transform, and load summarized facts into the data warehouse
- The star schema accelerates analytical queries by denormalizing and precomputing aggregates

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L10-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

## Detailed Component Analysis

### OLTP Schema: Entities and Relationships
The OLTP schema defines five core entities with clear relationships:
- Location and Weather are referenced by Accident
- Accident has one-to-many relationships with Vehicle and Person
- Foreign keys ensure referential integrity and cascading updates/deletes

```mermaid
classDiagram
class Location {
+int location_id
+decimal latitude
+decimal longitude
+string wkt
+string road_name
+string city
+string district
+string state
+string postal_code
}
class Weather {
+int weather_id
+datetime observed_at
+decimal latitude
+decimal longitude
+decimal temp_c
+decimal precipitation_mm
+int visibility_m
+decimal wind_speed_mps
+string weather_desc
}
class Accident {
+int accident_id
+string report_no
+datetime occurred_at
+int location_id
+string severity
+string collision_type
+string road_condition
+string light_condition
+int weather_id
+boolean alcohol_involved_flag
+int response_time_minutes
+decimal estimated_damage
+int num_vehicles
+int num_injured
+int num_fatalities
+datetime created_at
}
class Vehicle {
+int vehicle_id
+int accident_id
+string vehicle_type
+string vehicle_make
+string vehicle_model
+int vehicle_year
}
class Person {
+int person_id
+int accident_id
+string role
+int age
+string sex
+string injury_severity
}
Accident --> Location : "FK"
Accident --> Weather : "FK"
Vehicle --> Accident : "FK"
Person --> Accident : "FK"
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

### Data Warehouse: Star Schema and ETL
The data warehouse implements a classic star schema with:
- Dimension tables: DimDate, DimTime, DimLocation, DimWeather, DimVehicle, DimPerson, DimAccidentType
- Fact table: FactAccident with foreign keys to dimensions and numeric measures
- Bridge tables: BridgeAccidentVehicle and BridgeAccidentPerson for many-to-many relationships
- Aggregate tables: AggAccidentMonthly and AggAccidentDaily for performance

```mermaid
classDiagram
class DimDate {
+int date_key
+date full_date
+tinyint day_of_week
+string day_name
+tinyint day_of_month
+smallint day_of_year
+tinyint week_of_year
+tinyint month_number
+string month_name
+tinyint quarter
+smallint year_number
+tinyint fiscal_quarter
+boolean is_weekend
+boolean is_holiday
+string holiday_name
}
class DimTime {
+int time_key
+time full_time
+tinyint hour
+tinyint minute
+tinyint second
+char am_pm
+string time_of_day
+boolean is_rush_hour
}
class DimLocation {
+int location_key
+int location_id
+decimal latitude
+decimal longitude
+string wkt
+string road_name
+string city
+string district
+string state
+string postal_code
+string region
+string traffic_density_rating
+date effective_date
+date expiration_date
+boolean is_current
}
class DimWeather {
+int weather_key
+int weather_id
+string temp_range
+string precipitation_level
+string visibility_level
+string wind_level
+string weather_category
+string weather_desc
}
class DimVehicle {
+int vehicle_key
+int vehicle_id
+string vehicle_type
+string vehicle_make
+string vehicle_model
+int vehicle_year
+string vehicle_age_category
+string vehicle_category
}
class DimPerson {
+int person_key
+int person_id
+string role
+int age
+string age_group
+string sex
+string injury_severity
}
class DimAccidentType {
+int accident_type_key
+string severity
+string collision_type
+string road_condition
+string light_condition
+boolean alcohol_involved
+string accident_category
}
class FactAccident {
+int accident_key
+int date_key
+int time_key
+int location_key
+int weather_key
+int accident_type_key
+string report_no
+int response_time_minutes
+decimal estimated_damage
+int num_vehicles_involved
+int num_persons_involved
+int num_injured
+int num_fatalities
+int severity_score
+decimal economic_impact_score
+datetime etl_timestamp
+string source_system
}
class BridgeAccidentVehicle {
+int accident_key
+int vehicle_key
+int vehicle_count
}
class BridgeAccidentPerson {
+int accident_key
+int person_key
+int person_count
}
class AggAccidentMonthly {
+int year_month
+int location_key
+int accident_type_key
+int total_accidents
+int total_injured
+int total_fatalities
+decimal total_damage
+decimal avg_response_time
}
class AggAccidentDaily {
+int date_key
+int location_key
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
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L373)

ETL and analytics:
- Stored procedures populate dimensional calendars and load FactAccident from OLTP
- Sample analytics queries demonstrate trend analysis, hotspot detection, and time-based insights

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L218-L373)

### Transactions and Concurrency Control
The OLTP layer ensures reliable data operations through:
- Multi-statement transactions for atomic operations (registering accidents, adding vehicles/persons, deleting accidents)
- Savepoints for partial rollbacks and validation checks
- Optimistic locking with version columns to handle concurrent updates
- Pessimistic locking with SELECT ... FOR UPDATE/SHARE for exclusive access
- Deadlock prevention via consistent lock ordering and timeouts
- Isolation level demonstrations for different consistency requirements

```mermaid
sequenceDiagram
participant App as "Application"
participant Proc as "RegisterAccident"
participant Loc as "Location"
participant Wea as "Weather"
participant Acc as "Accident"
App->>Proc : "Call RegisterAccident(...)"
Proc->>Proc : "START TRANSACTION"
Proc->>Loc : "INSERT Location"
Loc-->>Proc : "location_id"
Proc->>Wea : "INSERT Weather"
Wea-->>Proc : "weather_id"
Proc->>Acc : "INSERT Accident(report_no, occurred_at, location_id, severity, collision_type, weather_id)"
Acc-->>Proc : "accident_id"
Proc->>Proc : "COMMIT"
Proc-->>App : "new_accident_id"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)

Concurrency control strategies:
- Optimistic locking with version increments and conflict detection
- SELECT ... FOR UPDATE/SHARE to serialize access during sensitive operations
- Consistent lock ordering to prevent deadlocks
- Session-level isolation level tuning for different use cases

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L216)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L38-L133)

### Normalization and Data Integrity
The OLTP schema is verified to be in Third Normal Form (3NF), balancing normalization principles with practical performance considerations:
- Atomic attributes and absence of repeating groups
- Full functional dependency on primary keys
- No transitive dependencies except intentional denormalizations for performance
- Recommended enhancements include lookup tables for categorical attributes and potential normalization of geographic hierarchies

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/norm/normalization_analysis.md#L1-L176)

### Practical Examples and Use Cases
Beginner-friendly examples:
- Reporting recent accidents with location and weather context
- Counting vehicles and persons involved in each incident
- Verifying referential integrity across entities

Developer-focused examples:
- ETL pipeline to populate DimDate and DimTime, then load FactAccident
- Analytics queries for monthly trends, weather impact, hotspots, and time-of-day patterns
- Batch imports with error handling and partial rollback capabilities

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L373)

## Dependency Analysis
The system exhibits clean separation of concerns:
- OLTP depends on itself for referential integrity
- DW depends on OLTP for source data and ETL procedures
- Bridge tables resolve many-to-many relationships between facts and dimensions
- Aggregate tables depend on fact and dimension keys for precomputed summaries

```mermaid
graph LR
ACC["Accident (OLTP)"] --> |FK| LOC["Location (OLTP)"]
ACC --> |FK| WEA["Weather (OLTP)"]
ACC --> |PK| VEH["Vehicle (OLTP)"]
ACC --> |PK| PER["Person (OLTP)"]
ACC --> |ETL| FACT["FactAccident (DW)"]
FACT --> |FK| DIM_DATE["DimDate (DW)"]
FACT --> |FK| DIM_TIME["DimTime (DW)"]
FACT --> |FK| DIM_LOC["DimLocation (DW)"]
FACT --> |FK| DIM_WEATHER["DimWeather (DW)"]
FACT --> |FK| DIM_TYPE["DimAccidentType (DW)"]
FACT --> |M:N| BR_V["BridgeAccidentVehicle (DW)"]
FACT --> |M:N| BR_P["BridgeAccidentPerson (DW)"]
AGG_M["AggAccidentMonthly (DW)"] --> |FK| FACT
AGG_D["AggAccidentDaily (DW)"] --> |FK| FACT
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L206)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L206)

## Performance Considerations
- Indexes on frequently queried columns in OLTP (e.g., occurred_at, severity, location_id, weather_id) improve write/read performance
- Star schema indexes on FactAccident foreign keys accelerate analytical joins
- Aggregate tables precompute summaries to reduce runtime computation
- ETL procedures batch loads and minimize long-running transactions
- Concurrency control strategies reduce lock contention and deadlock risk

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Deadlocks: ensure consistent lock ordering and set appropriate lock wait timeouts
- Dirty reads and phantom reads: select suitable isolation levels for the workload
- Concurrency conflicts: use optimistic locking with version columns for low-contention updates
- Long-running transactions: keep transaction scopes minimal and commit promptly
- ETL failures: validate dimension population and handle missing keys gracefully

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L97-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L174)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)

## Conclusion
The Integrated Road Accident Analysis System demonstrates a robust dual-layer architecture that harmonizes operational transaction processing with analytical insights. The OLTP layer captures incident data reliably, while the OLAP layer delivers powerful analytics through a well-designed star schema. Together, they support essential use cases such as real-time reporting, trend monitoring, and evidence-based policy development, enabling safer transportation environments.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Target Use Cases
- Operational reporting: immediate incident capture and updates
- Trend monitoring: monthly/yearly patterns, seasonal effects, and geographic hotspots
- Impact analysis: weather, time-of-day, and location influences on severity
- Resource planning: response time metrics and economic impact scoring

[No sources needed since this section provides general guidance]