# Data Normalization Analysis

<cite>
**Referenced Files in This Document**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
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
This document presents a comprehensive data normalization analysis for the Integrated Road Accident Analysis System. It evaluates the database schema against First Normal Form (1NF), Second Normal Form (2NF), and Third Normal Form (3NF), and documents design decisions that achieve normalization goals. It also identifies intentional denormalizations, explains their trade-offs, and provides recommendations for schema enhancements. The analysis covers functional dependencies, candidate keys, and transitive dependencies, and assesses the impact of normalization on system performance, data integrity, and query efficiency.

## Project Structure
The repository organizes normalization-related artifacts across schema creation, ER modeling, data warehouse design, and operational scripts:
- Schema creation script defines base entities and foreign keys.
- ER diagram illustrates entity relationships.
- Normalization analysis validates 1NF, 2NF, and 3NF compliance and documents denormalizations.
- Data warehouse star schema demonstrates dimensional modeling for analytics.
- Concurrency control and transaction scripts support robust operational behavior.

```mermaid
graph TB
subgraph "Schema Layer"
OLTP["OLTP Schema<br/>01_create_database.sql"]
ER["ER Diagram<br/>er_diagram.mmd"]
Norm["Normalization Analysis<br/>normalization_analysis.md"]
end
subgraph "Data Warehouse Layer"
DW["Star Schema<br/>star_schema_design.sql"]
end
subgraph "Operational Layer"
Tx["Transactions<br/>transaction_examples.sql"]
Lock["Concurrency Control<br/>locking_strategies.sql"]
Sample["Sample Data<br/>sample_data.sql"]
end
OLTP --> ER
OLTP --> Norm
OLTP --> Tx
OLTP --> Lock
OLTP --> Sample
OLTP --> DW
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

## Core Components
- Entities and Attributes: The OLTP schema defines five core entities—Location, Weather, Accident, Vehicle, and Person—with clearly defined primary keys and foreign key relationships.
- Functional Dependencies: Each non-key attribute depends on the primary key of its entity, satisfying 1NF and 2NF requirements.
- Candidate Keys: Surrogate keys serve as primary keys; composite keys are avoided to eliminate partial dependencies.
- Transitive Dependencies: The analysis confirms no transitive dependencies among non-key attributes within entities, validating 3NF compliance.
- Denormalizations: Summary counts (num_vehicles, num_injured, num_fatalities) are intentionally denormalized for query performance, with documented rationale.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L126)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L53-L137)

## Architecture Overview
The system employs a hybrid design combining an OLTP relational model for operational integrity and a data warehouse star schema for analytical reporting. The star schema introduces dimensional tables and fact tables with bridge tables for many-to-many relationships, enabling efficient aggregation and reporting.

```mermaid
graph TB
subgraph "OLTP Core"
A["Accident"]
L["Location"]
W["Weather"]
V["Vehicle"]
P["Person"]
end
subgraph "DW Star Schema"
F["FactAccident"]
D1["DimDate"]
D2["DimTime"]
DL["DimLocation"]
DW["DimWeather"]
DV["DimVehicle"]
DP["DimPerson"]
DAT["DimAccidentType"]
BAV["BridgeAccidentVehicle"]
BAP["BridgeAccidentPerson"]
AGG1["AggAccidentMonthly"]
AGG2["AggAccidentDaily"]
end
A --> L
A --> W
A --> V
A --> P
F --> D1
F --> D2
F --> DL
F --> DW
F --> DAT
F --> BAV
F --> BAP
F --> AGG1
F --> AGG2
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L126)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L174)

## Detailed Component Analysis

### First Normal Form (1NF)
- Atomicity: All attributes are atomic; no repeating groups exist.
- Uniqueness: Each row is unique via primary keys.
- Results: The schema passes 1NF verification across all entities.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L12-L30)

### Second Normal Form (2NF)
- Partial Dependencies: Eliminated by using single-column surrogate keys as primary keys.
- Full Functional Dependence: Non-key attributes depend on the entire primary key.
- Results: The schema passes 2NF verification for all entities.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L34-L74)

### Third Normal Form (3NF)
- Transitive Dependencies: Confirmed absent for all entities.
- Denormalizations: Summary counts are intentionally denormalized for performance; documented and justified.
- Recommendations: Suggest lookup tables for categorical attributes and potential normalization of geographic hierarchy.

```mermaid
flowchart TD
Start(["Entity Analysis"]) --> PKCheck["Check Primary Key Type"]
PKCheck --> SingleKey{"Single-column PK?"}
SingleKey --> |Yes| FDCheck["Verify Full FD on PK"]
SingleKey --> |No| PartialDep["Partial Dependency Present"]
FDCheck --> TransCheck["Check for Transitive Dependencies"]
PartialDep --> NF2Fail["Fail 2NF"]
TransCheck --> TransPresent{"Transitive Dependencies Found?"}
TransPresent --> |Yes| NF3Fail["Fail 3NF"]
TransPresent --> |No| NF3Pass["Pass 3NF"]
NF2Fail --> End(["End"])
NF3Fail --> End
NF3Pass --> End
```

**Diagram sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L78-L137)

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L78-L137)

### Functional Dependencies and Candidate Keys
- Candidate Keys: Surrogate keys serve as primary keys; composite keys are avoided.
- Functional Dependencies: Each non-key attribute depends solely on the primary key, ensuring 1NF and 2NF.
- Transitive Dependencies: None detected among non-key attributes; summary counts are acceptable denormalizations.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L53-L72)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L126)

### Intentional Denormalization Choices
- Summary Counts: num_vehicles, num_injured, num_fatalities are denormalized for query performance. This reduces the need for joins and aggregations in frequently executed reports.
- Justification: Trade-off favors query simplicity and speed over strict normalization; documented in the analysis.
- Impact: Simplifies reporting queries and improves performance for read-heavy workloads.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L113-L119)

### Data Warehouse Star Schema and Denormalization
- Dimension Tables: Separate tables for Date, Time, Location, Weather, Vehicle, Person, and Accident Type.
- Fact Table: Central FactAccident table aggregates measures and foreign keys to dimensions.
- Bridge Tables: BridgeAccidentVehicle and BridgeAccidentPerson resolve many-to-many relationships.
- Aggregate Tables: AggAccidentMonthly and AggAccidentDaily precompute summaries for performance.
- Denormalization Benefits: Enables fast analytical queries and reduces runtime computation.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L177-L216)

### ER Diagram Relationships
The ER diagram shows:
- One-to-many relationships from Location and Weather to Accident.
- One-to-many relationships from Accident to Vehicle and Person.
- These relationships underpin referential integrity and guide normalization decisions.

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Dependency Analysis
The OLTP schema enforces referential integrity through foreign keys, ensuring that entities remain normalized while maintaining data consistency.

```mermaid
erDiagram
LOCATION ||--o{ ACCIDENT : "occurs_at"
WEATHER ||--o{ ACCIDENT : "conditions_during"
ACCIDENT ||--o{ VEHICLE : "involves"
ACCIDENT ||--o{ PERSON : "involves"
```

**Diagram sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L6)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

## Performance Considerations
- Indexes: Strategic indexes on frequently queried columns improve query performance without compromising normalization.
- Denormalization: Summary counts and dimensional tables accelerate analytical queries.
- Transactions: Stored procedures encapsulate multi-step operations, ensuring atomicity and reducing overhead.
- Concurrency Control: Locking strategies and isolation levels balance consistency and throughput.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L24-L44)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L68-L102)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L137-L138)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)

## Troubleshooting Guide
- Deadlocks and Lock Contention: Use consistent lock ordering and set appropriate lock wait timeouts.
- Isolation Levels: Choose appropriate isolation levels for the workload to balance consistency and performance.
- Transaction Failures: Employ stored procedures with error handling and savepoints for partial rollbacks.
- Monitoring: Use information schema views to monitor locks and waits.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L138)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L215)

## Conclusion
The Integrated Road Accident Analysis System achieves full compliance with Third Normal Form (3NF) across core entities. The design balances normalization principles with practical performance considerations, including intentional denormalizations for query efficiency. The data warehouse star schema further enhances analytical capabilities through dimensional modeling and precomputed aggregates. Recommendations focus on lookup tables for categorical attributes and potential normalization of geographic hierarchies to strengthen referential integrity and maintainability.

## Appendices

### Recommendations for Schema Enhancements
- Lookup Tables: Create dedicated lookup tables for severity, collision_type, road_condition, light_condition, and injury_severity to enforce consistency and simplify maintenance.
- Vehicle Normalization: Consider separating vehicle_make and vehicle_model into reference tables if datasets grow large.
- Geographic Hierarchy: Normalize geographic data (City → District → State) if administrative boundaries change frequently.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L159-L169)

### Trade-offs Between Normalization and Query Complexity
- Benefits of Normalization: Reduced redundancy, improved data integrity, and simplified updates.
- Trade-offs: Increased join complexity and potential performance overhead for read-heavy workloads.
- Strategy: Apply normalization for operational integrity and use denormalization for analytics and reporting.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L141-L147)

### Guidance on Applying Normalization vs. Denormalization
- Use Normalization: When data integrity and update performance are priorities (operational OLTP).
- Use Denormalization: When query performance and reporting efficiency are priorities (analytical DW).
- Hybrid Approach: Combine normalized OLTP with dimensional modeling for analytics, as implemented in the star schema.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L174)