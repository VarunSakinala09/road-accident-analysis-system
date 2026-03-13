# Performance Monitoring

<cite>
**Referenced Files in This Document**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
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
This document provides comprehensive guidance for concurrency performance monitoring and optimization in the Road Accident Analysis System. It focuses on leveraging INFORMATION_SCHEMA views to monitor lock waits, active transactions, and lock contention. It documents queries for analyzing current lock status, identifying blocking transactions, and measuring lock wait times. It also explains performance metrics for evaluating concurrency effectiveness, interpreting lock wait information, setting up monitoring alerts, and optimizing lock performance based on system usage patterns. The goal is to help maintain optimal concurrency while ensuring data integrity and system responsiveness.

## Project Structure
The repository organizes concurrency control, schema design, transaction procedures, data warehouse design, and sample data across distinct areas. This layout supports both operational OLTP and analytical DW workloads, enabling targeted monitoring and optimization strategies.

```mermaid
graph TB
subgraph "Concurrency Control"
L1["locking_strategies.sql"]
end
subgraph "Schema"
S1["01_create_database.sql"]
N1["normalization_analysis.md"]
E1["er_diagram.mmd"]
end
subgraph "Transactions"
T1["transaction_examples.sql"]
end
subgraph "Data Warehouse"
D1["star_schema_design.sql"]
end
subgraph "Scripts"
SC1["sample_data.sql"]
end
L1 --> S1
T1 --> S1
D1 --> S1
SC1 --> S1
N1 --> S1
E1 --> S1
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Core Components
- Concurrency control and locking strategies with pessimistic and optimistic approaches, consistent ordering, and timeouts.
- Transaction procedures demonstrating atomicity, error handling, savepoints, and cascade deletes.
- INFORMATION_SCHEMA-based monitoring queries for lock waits and lock status.
- Schema design with foreign keys and indexes supporting concurrency and analytics.
- Data warehouse star schema with dimension and fact tables for reporting and aggregation.

Key implementation references:
- Locking strategies and INFORMATION_SCHEMA monitoring queries: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- Transaction procedures: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L215)
- Schema creation and constraints: [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L104-L127)
- DW star schema: [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L215)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L104-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

## Architecture Overview
The system comprises OLTP tables for operational data and a separate data warehouse for analytics. Concurrency control is implemented through stored procedures and INFORMATION_SCHEMA monitoring. The star schema supports efficient analytical queries while maintaining referential integrity in the OLTP schema.

```mermaid
graph TB
subgraph "OLTP"
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "DW"
DDATE["DimDate"]
DTIME["DimTime"]
DLOC["DimLocation"]
DWEA["DimWeather"]
DACC["DimAccidentType"]
DV["DimVehicle"]
DP["DimPerson"]
FACT["FactAccident"]
BR1["BridgeAccidentVehicle"]
BR2["BridgeAccidentPerson"]
AGG1["AggAccidentMonthly"]
AGG2["AggAccidentDaily"]
end
ACC -- "FK" --> LOC
ACC -- "FK" --> WEA
VEH -- "FK" --> ACC
PER -- "FK" --> ACC
FACT -- "FK" --> DDATE
FACT -- "FK" --> DTIME
FACT -- "FK" --> DLOC
FACT -- "FK" --> DWEA
FACT -- "FK" --> DACC
FACT -- "FK" --> DV
FACT -- "FK" --> DP
BR1 -- "FK" --> FACT
BR1 -- "FK" --> DV
BR2 -- "FK" --> FACT
BR2 -- "FK" --> DP
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L104-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

## Detailed Component Analysis

### Concurrency Control and Locking Strategies
- Pessimistic locking with SELECT FOR UPDATE and SELECT FOR SHARE to coordinate concurrent updates and reads.
- Optimistic locking using a version column with stored procedures to detect conflicts and signal retries.
- Table-level locks for bulk operations and report generation.
- Deadlock prevention via consistent lock ordering and configurable lock wait timeouts.
- Isolation level demonstrations to understand read phenomena and phantom reads.
- Gap locking prevention by ensuring unique indexes for record-level locking.

```mermaid
flowchart TD
Start(["Transaction Starts"]) --> ChooseLock["Choose Locking Strategy"]
ChooseLock --> Pessimistic{"Pessimistic?"}
Pessimistic --> |Yes| RowLock["SELECT ... FOR UPDATE / FOR SHARE"]
Pessimistic --> |No| Optimistic["Optimistic with Version"]
RowLock --> Update["Perform Updates"]
Optimistic --> CompareVersion["Compare Version"]
CompareVersion --> Conflict{"Conflict Detected?"}
Conflict --> |Yes| Rollback["Rollback and Signal Retry"]
Conflict --> |No| Commit["Commit"]
Update --> Commit
Commit --> End(["Transaction Ends"])
Rollback --> End
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L88)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L37-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L97-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L88)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L97-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)

### Transaction Procedures and Atomicity
- Procedures encapsulate multi-table updates with error handling and rollbacks.
- Savepoint usage enables partial rollback for validation steps.
- Cascade deletes ensure referential integrity during cleanup.

```mermaid
sequenceDiagram
participant App as "Application"
participant Proc as "Stored Procedure"
participant DB as "Database"
App->>Proc : "Call with parameters"
Proc->>DB : "START TRANSACTION"
Proc->>DB : "Insert/Update/Delete"
DB-->>Proc : "Rows affected"
Proc->>Proc : "Validation / Savepoint"
alt "Validation fails"
Proc->>DB : "ROLLBACK TO SAVEPOINT"
Proc-->>App : "Signal error"
else "Success"
Proc->>DB : "COMMIT"
Proc-->>App : "Success result"
end
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L215)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L150-L174)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L215)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L150-L174)

### INFORMATION_SCHEMA Monitoring Queries
- Lock waits: identifies waiting and blocking transactions with their queries and threads.
- Lock status: lists active locks with modes, types, tables, and indexes.
- These queries enable real-time diagnostics of concurrency bottlenecks.

```mermaid
sequenceDiagram
participant DBA as "DBA"
participant IS as "INFORMATION_SCHEMA"
participant TRX as "Active Transactions"
DBA->>IS : "Query innodb_lock_waits"
IS-->>DBA : "Waiting/Blocking pairs"
DBA->>IS : "Query innodb_locks"
IS-->>DBA : "Active locks"
DBA->>TRX : "Inspect trx_query and trx_mysql_thread_id"
TRX-->>DBA : "Context for blocking session"
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Schema Design and Indexes
- Foreign keys enforce referential integrity across OLTP tables.
- Indexes on frequently queried columns support concurrency and performance.
- Unique indexes prevent gap locking and improve insert concurrency.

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
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L104-L127)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L104-L127)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

### Data Warehouse Star Schema
- Dimension tables for time, location, weather, vehicle, person, and accident types.
- Fact table aggregates measures and links to dimensions.
- Bridge tables resolve many-to-many relationships.
- Aggregate tables optimize analytical queries.

```mermaid
graph TB
ACC["Accident (OLTP)"] --> FACT["FactAccident (DW)"]
LOC["Location (OLTP)"] --> DLOC["DimLocation (DW)"]
WEA["Weather (OLTP)"] --> DWEA["DimWeather (DW)"]
VEH["Vehicle (OLTP)"] --> DV["DimVehicle (DW)"]
PER["Person (OLTP)"] --> DP["DimPerson (DW)"]
FACT --> DDATE["DimDate"]
FACT --> DTIME["DimTime"]
FACT --> DLOC
FACT --> DWEA
FACT --> DACC["DimAccidentType"]
FACT --> DV
FACT --> DP
FACT --> BR1["BridgeAccidentVehicle"]
FACT --> BR2["BridgeAccidentPerson"]
BR1 --> DV
BR2 --> DP
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

## Dependency Analysis
- OLTP tables depend on foreign keys to maintain referential integrity.
- DW depends on OLTP for ETL and on dimensional tables for analytics.
- Locking strategies influence transaction dependencies and potential deadlocks.
- INFORMATION_SCHEMA queries depend on active transaction and lock metadata.

```mermaid
graph TB
ACC["Accident"] --> LOC["Location"]
ACC --> WEA["Weather"]
VEH["Vehicle"] --> ACC
PER["Person"] --> ACC
FACT["FactAccident"] --> ACC
FACT --> DLOC["DimLocation"]
FACT --> DWEA["DimWeather"]
FACT --> DV["DimVehicle"]
FACT --> DP["DimPerson"]
FACT --> DACC["DimAccidentType"]
FACT --> DDATE["DimDate"]
FACT --> DTIME["DimTime"]
BR1["BridgeAccidentVehicle"] --> FACT
BR1 --> DV
BR2["BridgeAccidentPerson"] --> FACT
BR2 --> DP
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L104-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L104-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

## Performance Considerations
- Keep transactions short to minimize lock duration and contention.
- Access tables and rows in a consistent order to prevent deadlocks.
- Use appropriate isolation levels for the workload (e.g., READ COMMITTED for OLTP).
- Leverage indexes to reduce lock contention and improve query performance.
- Prefer optimistic locking for low-conflict scenarios to avoid blocking.
- Configure lock wait timeouts to prevent indefinite blocking.
- Monitor for deadlocks and handle them in application code.
- Use SELECT FOR UPDATE only when necessary and release locks promptly.
- Commit or rollback transactions promptly to free resources.
- Avoid user interaction within transactions to reduce lock holding time.
- Prevent gap locking by ensuring unique indexes for record-level locking.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Use INFORMATION_SCHEMA queries to identify blocking and waiting transactions.
- Inspect active locks to understand lock modes, types, tables, and indexes.
- Review transaction queries and thread IDs to pinpoint problematic sessions.
- Adjust lock wait timeouts and isolation levels based on workload characteristics.
- Implement consistent lock ordering and optimistic locking to reduce deadlocks.
- Monitor and alert on sustained lock waits and high contention periods.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L97-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)

## Conclusion
By combining robust concurrency control mechanisms with INFORMATION_SCHEMA monitoring, the Road Accident Analysis System can achieve high concurrency while preserving data integrity and responsiveness. Short transactions, consistent ordering, appropriate isolation levels, and strategic indexing form the foundation of effective concurrency optimization. Regular monitoring and alerting on lock waits and contention enable proactive tuning and maintenance of system performance.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### A. INFORMATION_SCHEMA Monitoring Queries
- Lock waits: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L236)
- Lock status: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L238-L246)

### B. Transaction Procedures
- Register accident with all details: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)
- Add vehicle to accident: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L97)
- Add person to accident: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L108-L141)
- Delete accident cascade: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L152-L174)
- Update accident severity with audit: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

### C. Schema and Indexes
- Create database and tables: [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L10-L127)
- ER diagram: [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- Normalization analysis: [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)

### D. Data Warehouse Design
- Star schema and aggregates: [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L150)

### E. Sample Data
- Sample insertion script: [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)