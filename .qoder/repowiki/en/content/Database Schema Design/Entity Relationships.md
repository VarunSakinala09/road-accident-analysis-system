# Entity Relationships

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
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

## Introduction
This document provides comprehensive documentation for the relational design and entity relationships in the Road Accident Analysis System. It focuses on the foreign key constraints between the Accident, Location, Weather, Vehicle, and Person tables, explains referential integrity rules including ON DELETE SET NULL and ON DELETE CASCADE behaviors, and documents the parent-child relationships where Location and Weather act as master data tables referenced by Accident, while Vehicle and Person serve as child tables linked to Accident through foreign keys. Business logic behind cascade updates and null handling strategies is explained alongside diagrammatic representations of the relationships.

## Project Structure
The repository organizes database design artifacts across schema creation, data warehouse star schema, ER diagrams, and sample data. The core relational design is defined in the schema creation script, with the star schema extending the design for analytical reporting.

```mermaid
graph TB
subgraph "Relational Design"
SCHEMA["Schema Creation<br/>01_create_database.sql"]
ER["ER Diagram<br/>er_diagram.mmd"]
SAMPLE["Sample Data<br/>sample_data.sql"]
NORMAL["Normalization Analysis<br/>normalization_analysis.md"]
end
subgraph "Data Warehouse"
STAR["Star Schema Design<br/>star_schema_design.sql"]
end
SCHEMA --> ER
SCHEMA --> SAMPLE
SCHEMA --> NORMAL
SCHEMA --> STAR
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)

## Core Components
The system comprises five core tables with explicit foreign key relationships:

- Location: Master table storing geographical and address information
- Weather: Master table storing meteorological conditions
- Accident: Core incident table with foreign keys to Location and Weather
- Vehicle: Child table linked to Accident via accident_id
- Person: Child table linked to Accident via accident_id

Key design characteristics:
- Surrogate primary keys are used consistently across all tables
- Foreign key constraints enforce referential integrity
- Indexes are strategically placed on frequently queried columns
- Denormalized summary fields exist in the Accident table for performance

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L53-L72)

## Architecture Overview
The relational architecture follows a dimensional design pattern with master-detail relationships:

```mermaid
erDiagram
LOCATION ||--o{ ACCIDENT : "has_location"
WEATHER ||--o{ ACCIDENT : "has_weather"
ACCIDENT ||--o{ VEHICLE : "involved_vehicles"
ACCIDENT ||--o{ PERSON : "involved_persons"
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

### Foreign Key Constraints and Referential Integrity
The system enforces referential integrity through carefully designed foreign key constraints with specific cascade behaviors:

#### Location Relationship (Parent-Child)
- **Constraint**: Accident.location_id → Location.location_id
- **Behavior**: ON DELETE SET NULL, ON UPDATE CASCADE
- **Business Logic**: When a Location record is deleted, related accidents retain their accident records but lose the location association (location_id becomes NULL). Updates to Location IDs cascade to maintain referential integrity across the system.

#### Weather Relationship (Parent-Child)
- **Constraint**: Accident.weather_id → Weather.weather_id
- **Behavior**: ON DELETE SET NULL, ON UPDATE CASCADE
- **Business Logic**: Similar to Location, deletion removes the weather association while preserving the accident record. Updates propagate automatically.

#### Vehicle Relationship (Child-Parent)
- **Constraint**: Vehicle.accident_id → Accident.accident_id
- **Behavior**: ON DELETE CASCADE, ON UPDATE CASCADE
- **Business Logic**: When an Accident is deleted, all associated Vehicle records are automatically removed. Updates to Accident IDs cascade to maintain consistency.

#### Person Relationship (Child-Parent)
- **Constraint**: Person.accident_id → Accident.accident_id
- **Behavior**: ON DELETE CASCADE, ON UPDATE CASCADE
- **Business Logic**: Complete removal of Person records when their parent Accident is deleted, ensuring data cleanliness.

```mermaid
sequenceDiagram
participant App as "Application"
participant Acc as "Accident"
participant Loc as "Location"
participant Wea as "Weather"
participant Veh as "Vehicle"
participant Per as "Person"
App->>Loc : Delete Location
Loc-->>Acc : ON DELETE SET NULL
Acc-->>App : Location association cleared
App->>Wea : Delete Weather
Wea-->>Acc : ON DELETE SET NULL
Acc-->>App : Weather association cleared
App->>Acc : Delete Accident
Acc-->>Veh : ON DELETE CASCADE
Acc-->>Per : ON DELETE CASCADE
Veh-->>App : Vehicle records removed
Per-->>App : Person records removed
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

### Parent-Child Relationship Analysis
The system establishes clear hierarchical relationships:

#### Master Data Tables (Parents)
- **Location**: Geographic context for accidents
- **Weather**: Meteorological conditions during incidents

#### Incident Tables (Children)
- **Accident**: Core event records containing foreign keys to master data
- **Vehicle**: Details about vehicles involved in accidents
- **Person**: Details about individuals involved in accidents

#### Relationship Characteristics
- **Location and Weather as Parents**: Provide immutable reference data for accidents
- **Vehicle and Person as Children**: Depend on Accident existence for validity
- **Cascade Behavior**: Different strategies for different relationship types

```mermaid
classDiagram
class Location {
+int location_id
+decimal latitude
+decimal longitude
+string road_name
+string city
+string state
}
class Weather {
+int weather_id
+datetime observed_at
+decimal temp_c
+decimal precipitation_mm
+int visibility_m
+decimal wind_speed_mps
}
class Accident {
+int accident_id
+string report_no
+datetime occurred_at
+int location_id
+int weather_id
+string severity
+int num_vehicles
+int num_injured
+int num_fatalities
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
Location "1" o-- "0..*" Accident : "parent"
Weather "1" o-- "0..*" Accident : "parent"
Accident "1" o-- "0..*" Vehicle : "child"
Accident "1" o-- "0..*" Person : "child"
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

### Business Logic Behind Cascade Updates and Null Handling
The cascade strategies reflect business requirements:

#### ON DELETE SET NULL Strategy (Location, Weather)
- **Purpose**: Preserve accident records while removing contextual associations
- **Use Case**: Location or weather data cleanup without losing historical accident information
- **Data Integrity**: Maintains referential integrity by setting foreign keys to NULL

#### ON DELETE CASCADE Strategy (Vehicle, Person)
- **Purpose**: Ensure data cleanliness and prevent orphaned records
- **Use Case**: Complete removal of all accident-related details when an accident is deleted
- **Data Integrity**: Prevents inconsistent state with missing parent records

#### ON UPDATE CASCADE Strategy
- **Purpose**: Maintain referential integrity across updates
- **Use Case**: ID changes in master data tables propagate to all referencing records
- **Data Integrity**: Ensures consistency without manual update propagation

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

### Data Warehouse Integration
The star schema design extends the relational model for analytical reporting:

```mermaid
graph TB
subgraph "Operational Layer"
OLTP_ACC["Accident (OLTP)"]
OLTP_LOC["Location (OLTP)"]
OLTP_WEATHER["Weather (OLTP)"]
OLTP_VEH["Vehicle (OLTP)"]
OLTP_PER["Person (OLTP)"]
end
subgraph "Data Warehouse Layer"
DW_FACT["FactAccident"]
DW_LOC["DimLocation"]
DW_WEATHER["DimWeather"]
DW_VEH["DimVehicle"]
DW_PER["DimPerson"]
DW_TYPE["DimAccidentType"]
end
OLTP_ACC --> DW_FACT
OLTP_LOC --> DW_LOC
OLTP_WEATHER --> DW_WEATHER
OLTP_VEH --> DW_VEH
OLTP_PER --> DW_PER
OLTP_ACC --> DW_TYPE
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Dependency Analysis
The foreign key relationships create a dependency graph that ensures data integrity:

```mermaid
graph TD
ACC["Accident"] --> LOC["Location"]
ACC --> WEATHER["Weather"]
VEH["Vehicle"] --> ACC
PER["Person"] --> ACC
ACC -.ON DELETE SET NULL.-> LOC
ACC -.ON DELETE SET NULL.-> WEATHER
VEH -.ON DELETE CASCADE.-> ACC
PER -.ON DELETE CASCADE.-> ACC
ACC -.ON UPDATE CASCADE.-> LOC
ACC -.ON UPDATE CASCADE.-> WEATHER
VEH -.ON UPDATE CASCADE.-> ACC
PER -.ON UPDATE CASCADE.-> ACC
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

## Performance Considerations
The schema incorporates several performance optimization strategies:

### Indexing Strategy
- Spatial indexing on Location coordinates for geographic queries
- Temporal indexing on Weather observation times
- Composite indexes on frequently filtered columns
- Unique indexes on business keys (report_no)

### Denormalization Trade-offs
- Summary statistics in Accident table reduce join overhead
- Geographic hierarchy stored for query performance
- Weather categorization for analytical filtering

### Concurrency Control
- Optimistic locking with version columns prevents conflicts
- Select-for-update patterns for controlled access
- Consistent lock ordering prevents deadlocks
- Isolation level configurations for different use cases

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L24-L71)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L151-L176)

## Troubleshooting Guide
Common issues and resolutions:

### Foreign Key Constraint Violations
- **Symptom**: INSERT/UPDATE fails with foreign key error
- **Cause**: Referencing non-existent parent record
- **Resolution**: Verify parent record exists before creating child records

### Cascade Deletion Impact
- **Symptom**: Unexpected deletion of related records
- **Cause**: ON DELETE CASCADE behavior on Vehicle and Person
- **Resolution**: Backup data before bulk deletions; consider soft deletes

### Null Handling Strategy
- **Symptom**: Location/weather associations disappear after parent deletion
- **Cause**: ON DELETE SET NULL behavior
- **Resolution**: Implement audit trails; consider soft deletion for master data

### Concurrency Issues
- **Symptom**: Deadlocks or lock waits
- **Cause**: Inconsistent lock ordering or long-running transactions
- **Resolution**: Follow consistent lock ordering; keep transactions short

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

## Conclusion
The Road Accident Analysis System demonstrates robust relational design principles with clear parent-child relationships and thoughtful cascade strategies. The Location and Weather tables serve as stable master data references for Accident records, while Vehicle and Person tables maintain clean child-parent relationships. The combination of ON DELETE SET NULL and ON DELETE CASCADE behaviors, along with ON UPDATE CASCADE, ensures data integrity while supporting flexible operational requirements. The star schema extension provides strong analytical capabilities, and the comprehensive indexing and concurrency control strategies support both transactional and analytical workloads effectively.