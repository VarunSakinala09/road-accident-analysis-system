# Entity Relationship Diagram

<cite>
**Referenced Files in This Document**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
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
This document provides comprehensive documentation for the Entity Relationship Diagram (ERD) of the Road Accident Analysis System. It explains the visual representation of database entities, their attributes, and relationships. The ER diagram elements include entities, attributes, primary keys, foreign keys, and cardinality relationships. It interprets how Location and Weather serve as dimension-like tables while Accident acts as the central fact table, with Vehicle and Person as bridge entities. Guidance is provided on reading and understanding the ER diagram for database design and query optimization purposes.

## Project Structure
The ERD and related artifacts are organized across several modules:
- ER diagram definition in Markdown format for visualization
- OLTP (Online Transaction Processing) schema creation and constraints
- Data warehouse star schema design with dimensional modeling
- Sample data insertion and verification queries
- Normalization analysis validating 3NF compliance
- Concurrency control and locking strategies for high-concurrency environments

```mermaid
graph TB
subgraph "Documentation"
ER["ER Diagram<br/>er_diagram.mmd"]
end
subgraph "Database Layer"
OLTP["OLTP Schema<br/>01_create_database.sql"]
SAMPLE["Sample Data<br/>sample_data.sql"]
NORM["Normalization Analysis<br/>normalization_analysis.md"]
CONCUR["Concurrency Control<br/>locking_strategies.sql"]
end
subgraph "Data Warehouse Layer"
STAR["Star Schema<br/>star_schema_design.sql"]
end
ER --> OLTP
ER --> STAR
SAMPLE --> OLTP
NORM --> OLTP
CONCUR --> OLTP
STAR --> OLTP
```

**Diagram sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)

## Core Components
This section documents the entities, attributes, primary keys, foreign keys, and relationships as defined in the ER diagram and OLTP schema.

- Entities and Attributes
  - LOCATION: location_id (PK), latitude, longitude, wkt, road_name, city, district, state, postal_code
  - WEATHER: weather_id (PK), observed_at, latitude, longitude, temp_c, precipitation_mm, visibility_m, wind_speed_mps, weather_desc
  - ACCIDENT: accident_id (PK), report_no (UK), occurred_at, location_id (FK), severity, collision_type, road_condition, light_condition, weather_id (FK), alcohol_involved_flag, response_time_minutes, estimated_damage, num_vehicles, num_injured, num_fatalities, created_at
  - VEHICLE: vehicle_id (PK), accident_id (FK), vehicle_type, vehicle_make, vehicle_model, vehicle_year
  - PERSON: person_id (PK), accident_id (FK), role, age, sex, injury_severity

- Cardinality Relationships
  - LOCATION to ACCIDENT: one-to-many (||--o{)
  - WEATHER to ACCIDENT: one-to-many (||--o{)
  - ACCIDENT to VEHICLE: one-to-many (||--o{)
  - ACCIDENT to PERSON: one-to-many (||--o{)

- Foreign Keys
  - Accident.location_id references Location.location_id
  - Accident.weather_id references Weather.weather_id
  - Vehicle.accident_id references Accident.accident_id
  - Person.accident_id references Accident.accident_id

- Indexes and Constraints
  - Unique constraint on Accident.report_no
  - Indexes on frequently queried columns for performance
  - Cascade and set-null behaviors on foreign key updates/deletes

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L7-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)

## Architecture Overview
The system employs a hybrid approach combining an OLTP schema for operational data capture and a data warehouse star schema for analytical reporting. The ER diagram emphasizes the central fact table (Accident) with dimension-like tables (Location, Weather) and bridge entities (Vehicle, Person).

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
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

## Detailed Component Analysis

### OLTP Schema Entities
- LOCATION
  - Purpose: Geographical and address information for accident locations
  - Primary Key: location_id
  - Supporting indexes: coordinates and city/state for spatial and administrative queries
- WEATHER
  - Purpose: Meteorological conditions at the time of the incident
  - Primary Key: weather_id
  - Supporting indexes: observed_at and location coordinates for time-series and spatial joins
- ACCIDENT
  - Purpose: Central fact table capturing incident details
  - Primary Key: accident_id
  - Unique Key: report_no
  - Foreign Keys: location_id (to Location), weather_id (to Weather)
  - Summary measures: num_vehicles, num_injured, num_fatalities for performance
- VEHICLE
  - Purpose: Vehicles involved in accidents
  - Primary Key: vehicle_id
  - Foreign Key: accident_id (to Accident)
- PERSON
  - Purpose: Individuals involved in accidents
  - Primary Key: person_id
  - Foreign Key: accident_id (to Accident)

```mermaid
classDiagram
class LOCATION {
+int location_id PK
+decimal latitude
+decimal longitude
+string wkt
+string road_name
+string city
+string district
+string state
+string postal_code
}
class WEATHER {
+int weather_id PK
+datetime observed_at
+decimal latitude
+decimal longitude
+decimal temp_c
+decimal precipitation_mm
+int visibility_m
+decimal wind_speed_mps
+string weather_desc
}
class ACCIDENT {
+int accident_id PK
+string report_no UK
+datetime occurred_at
+int location_id FK
+string severity
+string collision_type
+string road_condition
+string light_condition
+int weather_id FK
+boolean alcohol_involved_flag
+int response_time_minutes
+decimal estimated_damage
+int num_vehicles
+int num_injured
+int num_fatalities
+datetime created_at
}
class VEHICLE {
+int vehicle_id PK
+int accident_id FK
+string vehicle_type
+string vehicle_make
+string vehicle_model
+int vehicle_year
}
class PERSON {
+int person_id PK
+int accident_id FK
+string role
+int age
+string sex
+string injury_severity
}
ACCIDENT --> LOCATION : "references"
ACCIDENT --> WEATHER : "references"
VEHICLE --> ACCIDENT : "belongs_to"
PERSON --> ACCIDENT : "belongs_to"
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

### Data Warehouse Star Schema
The star schema design transforms the OLTP entities into dimensional tables and a fact table for analytics:
- Dimension tables: DimDate, DimTime, DimLocation, DimWeather, DimVehicle, DimPerson, DimAccidentType
- Fact table: FactAccident with foreign keys to dimensions and measures
- Bridge tables: BridgeAccidentVehicle and BridgeAccidentPerson for many-to-many relationships
- Aggregate tables: AggAccidentMonthly and AggAccidentDaily for precomputed summaries
- ETL procedures: PopulateDimDate, PopulateDimTime, LoadFactAccidents

```mermaid
erDiagram
DimDate ||--o{ FactAccident : "has_date"
DimTime ||--o{ FactAccident : "has_time"
DimLocation ||--o{ FactAccident : "has_location"
DimWeather ||--o{ FactAccident : "has_weather"
DimAccidentType ||--o{ FactAccident : "has_type"
FactAccident ||--o{ BridgeAccidentVehicle : "bridges"
FactAccident ||--o{ BridgeAccidentPerson : "bridges"
DimVehicle ||--|| BridgeAccidentVehicle : "involved_in"
DimPerson ||--|| BridgeAccidentPerson : "involved_in"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L174)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L174)

### ERD Interpretation and Reading Guide
- Entities
  - LOCATION and WEATHER act as dimension-like tables providing contextual attributes for incidents
  - ACCIDENT is the central fact table containing incident facts and summary measures
  - VEHICLE and PERSON are bridge entities representing many-to-one relationships with ACCIDENT
- Attributes
  - Primary keys uniquely identify records within each entity
  - Foreign keys establish referential integrity across entities
  - Measures (e.g., num_vehicles, num_injured, num_fatalities) support analytical queries
- Cardinality
  - One-to-many relationships from dimension tables to the fact table
  - One-to-many relationships from the fact table to bridge entities
- Reading Tips
  - Start from the fact table (ACCIDENT) to understand incident-level facts
  - Join dimension tables to enrich context (location, weather)
  - Use bridge tables to analyze multi-vehicle and multi-person incidents
  - Leverage indexes and constraints for efficient joins and referential integrity

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)

## Dependency Analysis
This section analyzes dependencies between components and their relationships.

```mermaid
graph TB
ACC["Accident (fact)"]
LOC["Location (dimension)"]
WEA["Weather (dimension)"]
VEH["Vehicle (bridge)"]
PER["Person (bridge)"]
LOC --> ACC
WEA --> ACC
ACC --> VEH
ACC --> PER
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)

## Performance Considerations
- Indexes
  - Spatial and administrative indexes on Location (coordinates, city, state)
  - Temporal index on Weather (observed_at)
  - Composite indexes on Accident (occurred_at, severity, location_id, weather_id)
  - Foreign key indexes on Vehicle and Person (accident_id)
- Denormalization
  - Summary counts (num_vehicles, num_injured, num_fatalities) stored in Accident for faster aggregation
- Star Schema Benefits
  - Reduced join complexity in analytical queries
  - Precomputed aggregates in aggregate tables
  - Dedicated bridge tables for many-to-many relationships
- Concurrency Control
  - Optimistic locking with version columns for low-conflict updates
  - Pessimistic locking with SELECT ... FOR UPDATE/SHARE for high-integrity scenarios
  - Consistent lock ordering to prevent deadlocks
  - Appropriate isolation levels for different use cases

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L24-L102)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L35-L139)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L209-L216)

## Troubleshooting Guide
- Common Issues
  - Constraint violations when inserting records without valid foreign keys
  - Deadlocks during concurrent updates; resolve by adopting consistent lock ordering
  - Performance bottlenecks due to missing indexes on frequently joined columns
- Resolutions
  - Verify referential integrity before inserts/updates
  - Use consistent lock ordering and appropriate isolation levels
  - Add indexes on join and filter columns as needed
  - Monitor lock waits and adjust lock wait timeouts

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L139)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The ER diagram of the Road Accident Analysis System clearly delineates the central fact table (Accident) with dimension-like tables (Location, Weather) and bridge entities (Vehicle, Person). The OLTP schema ensures referential integrity and performance through indexes and constraints, while the star schema design optimizes analytical queries with dimensional modeling, bridge tables, and aggregate summaries. Understanding the ERD enables effective database design and query optimization for both operational and analytical workloads.

## Appendices
- Sample Data
  - Sample datasets for Location, Weather, Accident, Vehicle, and Person demonstrate realistic relationships and data distribution
- Normalization Analysis
  - Comprehensive verification of 3NF compliance and recommendations for potential improvements
- Concurrency Control
  - Practical examples of pessimistic and optimistic locking strategies, deadlock prevention, and isolation level demonstrations

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L141-L176)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)