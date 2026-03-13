# Database Schema Design

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
This document provides comprehensive data model documentation for the Road Accident Analysis System. It details the relational design of the core OLTP schema (Location, Weather, Accident, Vehicle, Person) and the data warehouse star schema (dimensions and facts). It explains entity relationships, constraints, indexes, normalization, referential integrity, and operational patterns such as transactions and concurrency control. Practical examples of table creation, constraints, and index usage are linked to the actual codebase.

## Project Structure
The repository organizes schema design artifacts across OLTP and data warehouse layers, along with supporting documentation and sample data.

```mermaid
graph TB
subgraph "OLTP Schema"
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Data Warehouse"
DDATE["DimDate"]
DTIME["DimTime"]
DLOC["DimLocation"]
DWEA["DimWeather"]
DVEH["DimVehicle"]
DPER["DimPerson"]
DAT["DimAccidentType"]
FACT["FactAccident"]
BR1["BridgeAccidentVehicle"]
BR2["BridgeAccidentPerson"]
AGG1["AggAccidentMonthly"]
AGG2["AggAccidentDaily"]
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
FACT --> BR1
FACT --> BR2
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L150)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
This section documents the core OLTP entities and their attributes, constraints, and indexes.

- Location
  - Purpose: Geographical and address information.
  - Primary key: location_id (auto-increment).
  - Fields: latitude, longitude, wkt, road_name, city, district, state, postal_code.
  - Indexes: idx_location_coords (latitude, longitude), idx_location_city (city), idx_location_state (state).

- Weather
  - Purpose: Meteorological conditions at time and place.
  - Primary key: weather_id (auto-increment).
  - Fields: observed_at, latitude, longitude, temp_c, precipitation_mm, visibility_m, wind_speed_mps, weather_desc.
  - Indexes: idx_weather_time (observed_at), idx_weather_location (latitude, longitude).

- Accident
  - Purpose: Core incident record.
  - Primary key: accident_id (auto-increment).
  - Unique: report_no.
  - Fields: occurred_at, location_id (FK), severity, collision_type, road_condition, light_condition, weather_id (FK), alcohol_involved_flag, response_time_minutes, estimated_damage, num_vehicles, num_injured, num_fatalities, created_at.
  - Indexes: idx_accident_time (occurred_at), idx_accident_severity (severity), idx_accident_location (location_id), idx_accident_weather (weather_id).

- Vehicle
  - Purpose: Vehicles involved in accidents.
  - Primary key: vehicle_id (auto-increment).
  - Fields: accident_id (FK), vehicle_type, vehicle_make, vehicle_model, vehicle_year.
  - Indexes: idx_vehicle_accident (accident_id), idx_vehicle_type (vehicle_type).

- Person
  - Purpose: Individuals involved in accidents.
  - Primary key: person_id (auto-increment).
  - Fields: accident_id (FK), role, age, sex, injury_severity.
  - Indexes: idx_person_accident (accident_id), idx_person_role (role).

Foreign key constraints:
- Accident.location_id → Location.location_id (ON DELETE SET NULL, ON UPDATE CASCADE)
- Accident.weather_id → Weather.weather_id (ON DELETE SET NULL, ON UPDATE CASCADE)
- Vehicle.accident_id → Accident.accident_id (ON DELETE CASCADE, ON UPDATE CASCADE)
- Person.accident_id → Accident.accident_id (ON DELETE CASCADE, ON UPDATE CASCADE)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

## Architecture Overview
The OLTP schema follows a star-like fact-bridge pattern around Accident. The data warehouse extends this with dimensional modeling for analytics.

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
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

## Detailed Component Analysis

### Location Table
- Purpose: Store precise location coordinates and hierarchical address fields.
- Data types and constraints:
  - location_id: int, PK, auto-increment.
  - latitude/longitude: decimal(10,6), NOT NULL.
  - wkt: varchar(100) for spatial representation.
  - city/district/state/postal_code: varchar fields for administrative locality.
- Indexes:
  - Composite index on (latitude, longitude) for proximity queries.
  - Separate indexes on city and state for filtering.
- Business constraints:
  - Coordinates are required for geospatial analytics.
  - Address hierarchy stored for reporting and joins.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L27)

### Weather Table
- Purpose: Capture weather conditions at the time and location of an accident.
- Data types and constraints:
  - weather_id: int, PK, auto-increment.
  - observed_at: datetime, NOT NULL.
  - temp_c, precipitation_mm, visibility_m, wind_speed_mps: numeric fields for metrics.
  - weather_desc: categorical description.
- Indexes:
  - Index on observed_at for time-series analytics.
  - Composite index on (latitude, longitude) for spatial joins.
- Business constraints:
  - observed_at aligns with accident occurrence time.
  - Metrics are independent measurements.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L33-L45)

### Accident Table
- Purpose: Central fact table capturing incident details and counts.
- Data types and constraints:
  - accident_id: int, PK, auto-increment.
  - report_no: unique identifier, NOT NULL.
  - occurred_at: datetime, NOT NULL.
  - location_id/weather_id: FKs to Location/Weather.
  - severity/collision_type/road_condition/light_condition: categorical fields.
  - alcohol_involved_flag: boolean indicator.
  - response_time_minutes, estimated_damage: numeric measures.
  - num_vehicles/num_injured/num_fatalities: summary counts (denormalized).
  - created_at: audit timestamp.
- Indexes:
  - Index on occurred_at for temporal queries.
  - Index on severity for categorization.
  - Indexes on FKs for joins.
- Referential integrity:
  - ON DELETE SET NULL for optional FKs (location_id, weather_id).
  - ON UPDATE CASCADE for cascading changes.
- Business constraints:
  - report_no uniqueness ensures traceability.
  - Denormalized counts improve analytical query performance.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)

### Vehicle Table
- Purpose: Track vehicles participating in accidents.
- Data types and constraints:
  - vehicle_id: int, PK, auto-increment.
  - accident_id: FK to Accident, NOT NULL.
  - vehicle_type/make/model/year: descriptive fields.
- Indexes:
  - Index on accident_id for grouping.
  - Index on vehicle_type for filtering.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L78-L87)

### Person Table
- Purpose: Track individuals involved in accidents.
- Data types and constraints:
  - person_id: int, PK, auto-increment.
  - accident_id: FK to Accident, NOT NULL.
  - role/age/sex/injury_severity: descriptive fields.
- Indexes:
  - Index on accident_id for grouping.
  - Index on role for filtering.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L93-L102)

### Data Warehouse Star Schema
The star schema separates dimensional and fact tables for analytics, with bridge tables for many-to-many relationships and aggregate tables for performance.

- Dimension tables:
  - DimDate: date_key (YYYYMMDD), calendar attributes.
  - DimTime: time_key (HHMMSS), time-of-day categorization.
  - DimLocation: location_key, normalized location attributes plus derived fields.
  - DimWeather: weather_key, derived categories from raw metrics.
  - DimVehicle: vehicle_key, normalized vehicle attributes plus derived categories.
  - DimPerson: person_key, normalized person attributes plus derived age group.
  - DimAccidentType: accident_type_key, normalized severity and collision descriptors.
- Fact table:
  - FactAccident: foreign keys to dimensions, degenerate dimension report_no, measures, calculated metrics, metadata.
- Bridge tables:
  - BridgeAccidentVehicle: composite PK (accident_key, vehicle_key), vehicle_count.
  - BridgeAccidentPerson: composite PK (accident_key, person_key), person_count.
- Aggregate tables:
  - AggAccidentMonthly: monthly summaries by location and type.
  - AggAccidentDaily: daily summaries by location.
- Indexes:
  - FactAccident indexed on FKs for joins.
- ETL procedures:
  - PopulateDimDate, PopulateDimTime, LoadFactAccidents demonstrate dimensional population and fact loading.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L373)

### Entity Relationship and Referential Integrity
- One-to-one: Location → Accident (optional), Weather → Accident (optional).
- One-to-many: Accident → Vehicle, Accident → Person.
- Many-to-many bridged via FactAccident and bridge tables.
- Referential actions:
  - Optional FKs set to NULL on delete, cascade updates.
  - Mandatory child entities cascade deletes to preserve integrity.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)

### Data Validation Rules and Business Constraints
- Uniqueness:
  - report_no is unique in Accident.
- Domain constraints:
  - Numeric counts default to zero; booleans default to false/zero where applicable.
  - Timestamps capture audit trail (created_at).
- Integrity checks:
  - Stored procedures enforce business rules (e.g., fatal severity requires at least one fatality).
- Normalization:
  - Verified up to 3NF; intentional denormalization for summary counts in Accident.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L141-L176)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

### Data Access Patterns and Indexing Strategies
- OLTP:
  - Indexes on frequently filtered/sorted columns (occurred_at, severity, location_id, weather_id, person/vehicle roles).
  - Composite indexes for spatial and multi-column filters.
- Data Warehouse:
  - FactAccident indexed on FKs to speed joins.
  - Aggregate tables precompute summaries for common analytics.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L24-L26)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L43-L44)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L68-L71)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L85-L86)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L100-L101)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)

### Concurrency Control and Transactions
- Pessimistic locking:
  - SELECT ... FOR UPDATE and SELECT ... FOR SHARE to serialize access.
- Optimistic locking:
  - Version column with stored procedure to detect conflicts.
- Table-level locking:
  - READ/WRITE locks for bulk operations.
- Deadlock prevention:
  - Consistent lock ordering across tables.
- Isolation levels:
  - Demonstrations of READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ, SERIALIZABLE.
- Counter increment procedures:
  - Atomic updates for num_vehicles, num_injured, num_fatalities.
- Gap locking:
  - Unique indexes to minimize gap locks.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L28)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L38-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L78-L88)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L138-L138)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L182-L208)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L216-L221)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Practical Examples from the Codebase
- Creating tables and indexes:
  - Location, Weather, Accident, Vehicle, Person table definitions and indexes.
- Defining foreign keys:
  - ALTER TABLE statements adding FK constraints with actions.
- Sample data insertion:
  - INSERT statements populating Location, Weather, Accident, Vehicle, Person.
- Transactional procedures:
  - RegisterAccident, AddVehicleToAccident, AddPersonToAccident, DeleteAccident, UpdateAccidentSeverity, BatchImportVehicles.
- Concurrency control:
  - SELECT FOR UPDATE/SHARE, optimistic update with version, consistent lock ordering, isolation level demonstrations.
- Data warehouse ETL:
  - PopulateDimDate, PopulateDimTime, LoadFactAccidents procedures.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L215)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L15-L131)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L224-L320)

## Dependency Analysis
The OLTP schema exhibits clear dependency chains: Accident depends on Location and Weather; Vehicle and Person depend on Accident. The data warehouse builds on these relationships through dimensional tables and bridge tables.

```mermaid
graph LR
LOC["Location"] --> ACC["Accident"]
WEA["Weather"] --> ACC
ACC --> VEH["Vehicle"]
ACC --> PER["Person"]
ACC --> |fact| FACT["FactAccident"]
LOC --> |dim| DLOC["DimLocation"]
WEA --> |dim| DWEA["DimWeather"]
ACC --> |dim| DAT["DimAccidentType"]
VEH --> |dim| DVEH["DimVehicle"]
PER --> |dim| DPER["DimPerson"]
FACT --> DDATE["DimDate"]
FACT --> DTIME["DimTime"]
FACT --> DLOC
FACT --> DWEA
FACT --> DAT
FACT -.-> BR1["BridgeAccidentVehicle"]
FACT -.-> BR2["BridgeAccidentPerson"]
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L174)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L174)

## Performance Considerations
- Index selection:
  - Spatial indexes on (latitude, longitude) for Location and Weather.
  - Time-based indexes on occurred_at and observed_at.
  - Role/type indexes on Vehicle and Person for filtering.
- Denormalization:
  - Summary counts in Accident improve analytical query performance.
- Data warehouse:
  - FactAccident indexed on FKs; aggregate tables precompute summaries.
- Concurrency:
  - Optimistic locking reduces contention; consistent ordering prevents deadlocks.
  - Unique indexes reduce gap locks for inserts.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Deadlocks:
  - Use consistent lock ordering and monitor lock waits via information_schema views.
- Isolation anomalies:
  - Choose appropriate isolation levels for the workload.
- Performance issues:
  - Verify indexes exist on filtered/sorted columns; review query plans.
- Data integrity:
  - Use stored procedures to enforce business rules; handle exceptions and rollbacks.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L138-L138)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L190-L215)

## Conclusion
The Road Accident Analysis System employs a clean OLTP schema with strong referential integrity and targeted indexes, complemented by a robust data warehouse star schema for analytics. The design balances normalization principles with pragmatic denormalization and dimensional modeling to support efficient querying and reporting. Transactions and concurrency control mechanisms ensure data consistency under load.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Appendix A: Entity-Relationship Visualizations
- ER diagram of OLTP entities and relationships.

```mermaid
erDiagram
LOCATION ||--o{ ACCIDENT : "occurs_at"
WEATHER ||--o{ ACCIDENT : "conditions_during"
ACCIDENT ||--o{ VEHICLE : "involves"
ACCIDENT ||--o{ PERSON : "involves"
```

**Diagram sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L6)

### Appendix B: Normalization Summary
- 1NF, 2NF, 3NF verification and recommendations.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L141-L176)