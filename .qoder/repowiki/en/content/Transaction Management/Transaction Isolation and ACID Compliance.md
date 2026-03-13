# Transaction Isolation and ACID Compliance

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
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
This document explains transaction isolation levels and ACID compliance in the Road Accident Analysis System. It covers how isolation is configured, read/write consistency guarantees, deadlock prevention strategies, and how stored procedures enforce atomicity, consistency, isolation, and durability across concurrent operations. It also provides examples of concurrent access scenarios, locking behavior, transaction serialization, performance implications of different isolation levels, and monitoring techniques for transaction conflicts and deadlocks.

## Project Structure
The system organizes transaction and concurrency control logic alongside the core schema and data warehouse design. The relevant components include:
- Core schema with foreign key relationships and indexes
- Concurrency control scripts demonstrating locking strategies and isolation level configurations
- Stored procedures that model ACID-compliant transactional workflows
- Data warehouse star schema for analytical reporting and ETL procedures
- Supporting documents for normalization and sample data

```mermaid
graph TB
subgraph "Core OLTP Schema"
LOC["Location"]
WTHR["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Concurrency Control"
LCK["Locking Strategies<br/>Pessimistic/Optimistic/Table Locks"]
ISO["Isolation Levels<br/>READ UNCOMMITTED/READ COMMITTED/REPEATABLE READ/SERIALIZABLE"]
MON["Monitoring<br/>Lock Waits/Locks"]
end
subgraph "Transactional Procedures"
REG["RegisterAccident"]
ADDV["AddVehicleToAccident"]
ADDP["AddPersonToAccident"]
DEL["DeleteAccident"]
UPD["UpdateAccidentSeverity"]
INC["IncrementAccidentCounter"]
OPT["UpdateAccidentOptimistic"]
CL["UpdateAccidentWithConsistentLocking"]
end
subgraph "Data Warehouse"
DATEDIM["DimDate"]
TIMEDIM["DimTime"]
LOCDIM["DimLocation"]
WEADIM["DimWeather"]
VEHDIM["DimVehicle"]
PERDIM["DimPerson"]
TYPE["DimAccidentType"]
FACT["FactAccident"]
BRIDGE1["BridgeAccidentVehicle"]
BRIDGE2["BridgeAccidentPerson"]
AGG["Aggregated Tables"]
ETL["ETL Procedures"]
end
ACC <- --> LOC
ACC <- --> WTHR
VEH --> ACC
PER --> ACC
REG --> LOC
REG --> WTHR
REG --> ACC
ADDV --> ACC
ADDP --> ACC
CL --> LOC
CL --> WTHR
CL --> ACC
CL --> VEH
CL --> PER
OPT --> ACC
FACT --> DATEDIM
FACT --> TIMEDIM
FACT --> LOCDIM
FACT --> WEADIM
FACT --> TYPE
FACT --> BRIDGE1
FACT --> BRIDGE2
BRIDGE1 --> VEHDIM
BRIDGE2 --> PERDIM
AGG --> FACT
ETL --> FACT
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L133)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L176)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L175)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
- Isolation level configuration and demonstrations
- Pessimistic locking with SELECT FOR UPDATE/SHARE
- Optimistic locking with version columns
- Table-level locks for bulk operations
- Deadlock prevention via consistent lock ordering and timeouts
- Transactional stored procedures enforcing atomicity and consistency
- Monitoring queries for lock waits and active locks

Key implementation references:
- Isolation level demonstrations and reset
- Pessimistic and optimistic locking procedures
- Consistent lock ordering procedure
- Transactional procedures for register, add vehicle/person, delete, update severity, increment counters
- Monitoring queries for lock waits and lock status

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L174)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L38-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L138-L138)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L182-L210)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L176)

## Architecture Overview
The system separates operational OLTP transactions from analytical ETL processes. OLTP procedures encapsulate ACID semantics, while the data warehouse provides aggregated views and ETL routines for reporting.

```mermaid
sequenceDiagram
participant App as "Application"
participant Proc as "Transactional Procedure"
participant DB as "MySQL InnoDB"
participant DW as "Data Warehouse"
App->>Proc : "Call RegisterAccident(...)"
Proc->>DB : "START TRANSACTION"
Proc->>DB : "INSERT Location"
Proc->>DB : "INSERT Weather"
Proc->>DB : "INSERT Accident"
Proc->>DB : "COMMIT"
Proc-->>App : "new_accident_id"
App->>DW : "LoadFactAccidents()"
DW->>DB : "SELECT from OLTP"
DW->>DW : "INSERT into FactAccident"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

## Detailed Component Analysis

### Isolation Level Configuration and Guarantees
- READ UNCOMMITTED: Allows dirty reads; demonstrates reading uncommitted data.
- READ COMMITTED: Default for many systems; reads only committed data.
- REPEATABLE READ: Default for MySQL InnoDB; repeatable reads within a transaction; phantom reads possible.
- SERIALIZABLE: Strictest isolation; range-locks prevent phantom reads.

Guarantees demonstrated:
- Atomicity: All-or-nothing semantics via explicit transaction blocks and handlers.
- Consistency: Referential integrity enforced by foreign keys; validation via stored procedures.
- Isolation: Configurable isolation levels; consistent lock ordering prevents deadlocks.
- Durability: Transactions commit to persistent storage.

Practical implications:
- Lower isolation levels increase throughput but risk inconsistent reads.
- SERIALIZABLE reduces concurrency and increases lock contention.
- REPEATABLE READ balances consistency and concurrency for typical OLTP.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L174)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)

### Pessimistic Locking with SELECT FOR UPDATE and SELECT FOR SHARE
- SELECT FOR UPDATE: Locks selected rows exclusively for update, preventing concurrent modifications until commit.
- SELECT FOR SHARE: Allows reads but blocks writes, useful for report generation.

Behavior:
- Prevents lost updates and ensures consistent reads during a transaction window.
- Requires careful ordering to avoid deadlocks.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L28)

### Optimistic Locking with Version Columns
- Adds a version column to track concurrent modifications.
- Updates use a version check; if mismatch, the transaction rolls back and signals conflict.

Benefits:
- Reduces lock contention in low-conflict scenarios.
- Encourages retries with refreshed data.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L69)

### Table-Level Locking for Bulk Operations
- READ LOCK: Blocks writes, allows reads; suitable for report generation.
- WRITE LOCK: Exclusive access; suitable for bulk imports.

Guidance:
- Use sparingly; prefer row-level locks for concurrency.
- Combine with transaction boundaries to minimize lock duration.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L75-L88)

### Deadlock Prevention Strategies
- Consistent lock ordering: Always lock tables in a fixed order to prevent cycles.
- Lock wait timeout: Limits blocking duration to prevent indefinite stalls.
- Exception handling: Rollback on errors and rethrow to surface issues.

Example procedure demonstrates consistent ordering across Location, Weather, Accident, Vehicle, and Person.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)

### Transactional Stored Procedures and ACID Enforcement
- RegisterAccident: Inserts Location, Weather, and Accident; commits only if all succeed.
- AddVehicleToAccident: Inserts Vehicle and increments num_vehicles atomically.
- AddPersonToAccident: Inserts Person and updates injury counts based on severity.
- DeleteAccident: Cascades deletes safely; relies on foreign key constraints.
- UpdateAccidentSeverity: Uses savepoints for partial rollback on validation failure.
- IncrementAccidentCounter: Performs atomic counter increments for vehicles/injured/fatalities.
- UpdateAccidentOptimistic: Implements optimistic locking with version checks.
- UpdateAccidentWithConsistentLocking: Demonstrates consistent lock ordering across related tables.

These procedures enforce:
- Atomicity: All steps succeed or all roll back.
- Consistency: Referential integrity and business rules validated.
- Isolation: Controlled by session isolation level and locking.
- Durability: Persistent commit.

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L176)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L224-L261)

### Data Warehouse Integration and ETL
- Star schema design with dimension and fact tables.
- ETL procedures populate dimensional tables and fact tables from OLTP.
- Aggregated tables support analytical queries efficiently.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L175)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

## Dependency Analysis
Foreign key relationships ensure referential integrity and drive cascading operations. The OLTP schema defines:
- Accident references Location and Weather
- Vehicle and Person reference Accident

```mermaid
erDiagram
LOCATION {
int location_id PK
decimal latitude
decimal longitude
varchar wkt
varchar road_name
varchar city
varchar district
varchar state
varchar postal_code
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
varchar weather_desc
}
ACCIDENT {
int accident_id PK
varchar report_no UK
datetime occurred_at
int location_id FK
varchar severity
varchar collision_type
varchar road_condition
varchar light_condition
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
varchar vehicle_type
varchar vehicle_make
varchar vehicle_model
int vehicle_year
}
PERSON {
int person_id PK
int accident_id FK
varchar role
int age
varchar sex
varchar injury_severity
}
LOCATION ||--o{ ACCIDENT : "references"
WEATHER ||--o{ ACCIDENT : "references"
ACCIDENT ||--o{ VEHICLE : "references"
ACCIDENT ||--o{ PERSON : "references"
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L107-L127)

## Performance Considerations
- Isolation level trade-offs:
  - READ UNCOMMITTED: Highest throughput, lowest consistency.
  - READ COMMITTED: Balanced; avoids dirty reads.
  - REPEATABLE READ: Good balance; phantom reads possible.
  - SERIALIZABLE: Lowest concurrency, highest consistency.
- Locking strategies:
  - Pessimistic locking reduces phantom reads but increases contention.
  - Optimistic locking reduces contention but requires retries.
  - Table locks should be reserved for bulk operations.
- Indexes and unique constraints:
  - Unique indexes reduce gap locking and improve concurrency for inserts.
- Monitoring:
  - Use lock wait and lock status queries to detect contention and deadlocks.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and remedies:
- Deadlocks:
  - Ensure consistent lock ordering across procedures.
  - Set reasonable lock wait timeouts.
  - Retry optimistic updates on version mismatch.
- Dirty reads/Non-repeatable reads:
  - Adjust isolation level to READ COMMITTED or higher.
  - Use SELECT FOR UPDATE for critical reads.
- Excessive blocking:
  - Minimize transaction duration.
  - Use appropriate indexes to reduce lock scope.
  - Prefer row-level locks over table locks.

Monitoring queries:
- Lock waits: identifies blocking and waiting transactions.
- Lock status: inspect active locks and modes.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The Road Accident Analysis System implements robust transactional controls through stored procedures and concurrency strategies. By configuring isolation levels appropriately, applying consistent locking orders, and leveraging both pessimistic and optimistic approaches, the system achieves strong ACID compliance under concurrent workloads. The data warehouse design complements OLTP operations with efficient ETL and aggregation for analytics.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Recommended Isolation Level Configuration
- Operational OLTP (high concurrency): REPEATABLE READ
- Reporting/Analytics (low concurrency): READ COMMITTED or SERIALIZABLE as needed
- High-integrity updates: SERIALIZABLE with controlled scope

[No sources needed since this section provides general guidance]

### Sample Data and Verification
Sample datasets are provided to validate schema relationships and basic queries.

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)

### Normalization Context
The schema is verified to be in Third Normal Form with documented intentional denormalizations for performance.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)