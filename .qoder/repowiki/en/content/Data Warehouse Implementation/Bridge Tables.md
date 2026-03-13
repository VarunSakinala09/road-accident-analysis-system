# Bridge Tables

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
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
This document provides comprehensive documentation for the bridge tables in the Road Accident Analysis System data warehouse. It focuses on the BridgeAccidentVehicle and BridgeAccidentPerson tables that model many-to-many relationships between accidents and vehicles/persons. The documentation covers table structures, composite primary keys, foreign key relationships, and the business logic for counting multiple involvements. It also explains the bridge table pattern’s role in enabling complex analytical queries, provides examples of bridge table population during ETL, outlines query patterns for multi-vehicle and multi-person accident analysis, and addresses performance considerations for handling large many-to-many relationships.

## Project Structure
The bridge tables are part of the data warehouse star schema design and are complemented by the operational OLTP schema and sample data. The ER diagram illustrates the many-to-many relationships that the bridge tables resolve.

```mermaid
graph TB
subgraph "Operational OLTP"
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Data Warehouse"
FACT["FactAccident"]
BRV["BridgeAccidentVehicle"]
BRP["BridgeAccidentPerson"]
DIMV["DimVehicle"]
DIMP["DimPerson"]
end
ACC -- "many-to-many" --> VEH
ACC -- "many-to-many" --> PER
FACT -- "fact" --> ACC
FACT -- "bridge" --> BRV
FACT -- "bridge" --> BRP
BRV -- "dimension" --> DIMV
BRP -- "dimension" --> DIMP
```

**Diagram sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L155-L174)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L48-L102)

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L155-L174)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L48-L102)

## Core Components
- BridgeAccidentVehicle: Resolves many-to-many between FactAccident and DimVehicle. It includes a composite primary key and a vehicle_count field to support counting multiple vehicles per accident.
- BridgeAccidentPerson: Resolves many-to-many between FactAccident and DimPerson. It includes a composite primary key and a person_count field to support counting multiple persons per accident.

Key characteristics:
- Composite primary keys: (accident_key, vehicle_key) and (accident_key, person_key) ensure uniqueness and prevent duplicates.
- Foreign keys: Both tables reference dimension keys in the fact table and dimension tables, maintaining referential integrity.
- Count fields: vehicle_count and person_count default to 1, enabling straightforward aggregation for multi-involvement analysis.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)

## Architecture Overview
The bridge tables integrate with the star schema to support complex analytical queries. The ETL process loads FactAccident and dimensions, then populates the bridge tables to reflect many-to-many relationships. This enables analysts to pivot on vehicles and persons, compute counts, and derive insights across multiple involvements.

```mermaid
sequenceDiagram
participant OLTP as "OLTP : Accident/Vehicle/Person"
participant ETL as "ETL : LoadFactAccidents"
participant DW as "DW : FactAccident"
participant BRV as "DW : BridgeAccidentVehicle"
participant BRP as "DW : BridgeAccidentPerson"
participant DIMV as "DW : DimVehicle"
participant DIMP as "DW : DimPerson"
OLTP->>ETL : Source data (Accident, Vehicle, Person)
ETL->>DW : Insert FactAccident rows
ETL->>DIMV : Upsert DimVehicle rows
ETL->>DIMP : Upsert DimPerson rows
ETL->>BRV : Insert BridgeAccidentVehicle entries
ETL->>BRP : Insert BridgeAccidentPerson entries
DW-->>BRV : Link via accident_key
DW-->>BRP : Link via accident_key
DIMV-->>BRV : Link via vehicle_key
DIMP-->>BRP : Link via person_key
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)

## Detailed Component Analysis

### BridgeAccidentVehicle
- Purpose: Model many-to-many between accidents and vehicles.
- Structure:
  - accident_key: Links to FactAccident.
  - vehicle_key: Links to DimVehicle.
  - vehicle_count: Defaults to 1; can be incremented for multi-vehicle accidents.
- Composite primary key: (accident_key, vehicle_key).
- Foreign key constraints:
  - References FactAccident(accident_key).
  - References DimVehicle(vehicle_key).

```mermaid
classDiagram
class FactAccident {
+int accident_key
+int date_key
+int time_key
+int location_key
+int weather_key
+int accident_type_key
+string report_no
+int num_vehicles_involved
+int num_persons_involved
+int num_injured
+int num_fatalities
}
class DimVehicle {
+int vehicle_key
+int vehicle_id
+string vehicle_type
+string vehicle_make
+string vehicle_model
+int vehicle_year
}
class BridgeAccidentVehicle {
+int accident_key
+int vehicle_key
+int vehicle_count
+PRIMARY KEY (accident_key, vehicle_key)
+FOREIGN KEY (accident_key) REFERENCES FactAccident(accident_key)
+FOREIGN KEY (vehicle_key) REFERENCES DimVehicle(vehicle_key)
}
FactAccident "1" <-- "many" BridgeAccidentVehicle : "links"
DimVehicle "1" <-- "many" BridgeAccidentVehicle : "links"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L77-L87)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L164)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L164)

### BridgeAccidentPerson
- Purpose: Model many-to-many between accidents and persons.
- Structure:
  - accident_key: Links to FactAccident.
  - person_key: Links to DimPerson.
  - person_count: Defaults to 1; can be incremented for multi-person accidents.
- Composite primary key: (accident_key, person_key).
- Foreign key constraints:
  - References FactAccident(accident_key).
  - References DimPerson(person_key).

```mermaid
classDiagram
class FactAccident {
+int accident_key
+int date_key
+int time_key
+int location_key
+int weather_key
+int accident_type_key
+string report_no
+int num_vehicles_involved
+int num_persons_involved
+int num_injured
+int num_fatalities
}
class DimPerson {
+int person_key
+int person_id
+string role
+int age
+string sex
+string injury_severity
}
class BridgeAccidentPerson {
+int accident_key
+int person_key
+int person_count
+PRIMARY KEY (accident_key, person_key)
+FOREIGN KEY (accident_key) REFERENCES FactAccident(accident_key)
+FOREIGN KEY (person_key) REFERENCES DimPerson(person_key)
}
FactAccident "1" <-- "many" BridgeAccidentPerson : "links"
DimPerson "1" <-- "many" BridgeAccidentPerson : "links"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L89-L98)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L166-L174)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L166-L174)

### Bridge Table Population During ETL
- ETL procedure LoadFactAccidents:
  - Inserts FactAccident rows from the OLTP Accident table.
  - Computes num_persons_involved using a correlated subquery that counts Person records linked to each accident.
  - Populates bridge tables by joining FactAccident with DimVehicle and DimPerson to create BridgeAccidentVehicle and BridgeAccidentPerson entries.
- Business logic for counting multiple involvements:
  - vehicle_count defaults to 1; can be adjusted when populating bridge tables for multi-vehicle scenarios.
  - person_count defaults to 1; can be adjusted when populating bridge tables for multi-person scenarios.

```mermaid
flowchart TD
Start(["ETL Start"]) --> LoadAcc["Load FactAccident"]
LoadAcc --> ComputePersons["Compute num_persons_involved"]
ComputePersons --> UpsertV["Upsert DimVehicle"]
UpsertV --> UpsertP["Upsert DimPerson"]
UpsertP --> InsertBRV["Insert BridgeAccidentVehicle"]
InsertBRV --> InsertBRP["Insert BridgeAccidentPerson"]
InsertBRP --> End(["ETL Complete"])
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

### Query Patterns for Multi-Vehicle and Multi-Person Accident Analysis
- Multi-vehicle analysis:
  - Join FactAccident with BridgeAccidentVehicle and DimVehicle to analyze vehicle involvement by type, make, or model.
  - Use person_count and vehicle_count to aggregate totals and compute averages.
- Multi-person analysis:
  - Join FactAccident with BridgeAccidentPerson and DimPerson to analyze roles, ages, and injury severities.
  - Group by person-related dimensions to derive counts and severity distributions.
- Cross-dimensional analysis:
  - Combine bridge tables with time, location, and weather dimensions to explore temporal and environmental factors in multi-involvement events.

[No sources needed since this section provides conceptual query patterns without analyzing specific files]

## Dependency Analysis
- BridgeAccidentVehicle depends on:
  - FactAccident: Provides the accident_key for linking.
  - DimVehicle: Provides the vehicle_key for linking.
- BridgeAccidentPerson depends on:
  - FactAccident: Provides the accident_key for linking.
  - DimPerson: Provides the person_key for linking.
- The star schema design enforces referential integrity via foreign key constraints and uses composite primary keys to ensure unique bridge entries.

```mermaid
graph LR
FACT["FactAccident"] --> BRV["BridgeAccidentVehicle"]
FACT --> BRP["BridgeAccidentPerson"]
DIMV["DimVehicle"] --> BRV
DIMP["DimPerson"] --> BRP
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)

## Performance Considerations
- Indexing:
  - FactAccident includes indexes on date_key, location_key, weather_key, and accident_type_key to accelerate joins and filtering.
  - Consider adding indexes on bridge tables’ foreign keys to improve join performance.
- Composite primary keys:
  - The composite primary keys in bridge tables prevent duplicates and support efficient lookups.
- Denormalization:
  - FactAccident stores summary counts (num_vehicles_involved, num_persons_involved) to reduce the need for joins in simple aggregations.
- Concurrency:
  - Use appropriate isolation levels and locking strategies during ETL and reporting to minimize contention.
  - Apply consistent lock ordering and set lock wait timeouts to prevent deadlocks.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L139)

## Troubleshooting Guide
- Duplicate bridge entries:
  - Ensure composite primary keys are respected; verify that (accident_key, vehicle_key) and (accident_key, person_key) are unique.
- Referential integrity errors:
  - Confirm that all referenced keys exist in FactAccident, DimVehicle, and DimPerson before inserting into bridge tables.
- ETL failures:
  - Validate that LoadFactAccidents completes successfully and that DimVehicle and DimPerson are populated prior to bridge insertion.
- Concurrency issues:
  - Use consistent lock ordering and appropriate isolation levels; monitor lock waits and adjust timeouts as needed.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L139)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)

## Conclusion
The BridgeAccidentVehicle and BridgeAccidentPerson tables implement the bridge table pattern to resolve many-to-many relationships in the Road Accident Analysis System. They provide robust composite primary keys, enforce referential integrity, and support counting multiple involvements through dedicated count fields. Together with the star schema and ETL procedures, they enable complex analytical queries across vehicles and persons, while performance considerations and concurrency controls help manage large datasets effectively.