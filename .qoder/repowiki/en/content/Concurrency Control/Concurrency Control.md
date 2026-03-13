# Concurrency Control

<cite>
**Referenced Files in This Document**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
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
This document explains the concurrency control mechanisms implemented in the Road Accident Analysis System. It covers row-level locks, table-level locks, shared/exclusive lock combinations, isolation levels, deadlock prevention, timeouts, optimistic locking, and monitoring tools. Practical examples demonstrate lock acquisition and release patterns, conflict resolution, and performance implications. Guidance is included for diagnosing and resolving common concurrency issues such as deadlocks, lock timeouts, and performance bottlenecks.

## Project Structure
The concurrency control and transaction-related materials are organized under dedicated folders:
- Database schema and constraints define the relational model and foreign keys.
- Concurrency control scripts demonstrate locking strategies, isolation levels, and monitoring.
- Transaction examples show atomic operations and error handling patterns.
- Data warehouse design illustrates read-heavy analytics and ETL procedures.
- Sample data provides realistic datasets for testing and validation.

```mermaid
graph TB
subgraph "Database Layer"
SCHEMA["Schema: 01_create_database.sql"]
CONC["Concurrency: locking_strategies.sql"]
TXNS["Transactions: transaction_examples.sql"]
end
subgraph "Data Warehouse"
DW["Star Schema: star_schema_design.sql"]
end
subgraph "Support Scripts"
SAMPLE["Sample Data: sample_data.sql"]
end
SCHEMA --> CONC
SCHEMA --> TXNS
CONC --> DW
SAMPLE --> SCHEMA
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

## Core Components
- Row-level locking with SELECT FOR UPDATE and SELECT FOR SHARE demonstrates shared/exclusive lock combinations for concurrent reads and updates.
- Optimistic locking with a version column prevents conflicts by validating updates against the last known state.
- Table-level locking with LOCK TABLES provides exclusive or shared access for bulk operations.
- Deadlock prevention through consistent lock ordering and explicit error handling.
- Isolation level configuration and demonstrations across READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ, and SERIALIZABLE.
- Monitoring queries for lock waits and lock status using information_schema tables.
- Transaction procedures illustrate atomicity, savepoints, and error handling patterns.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L28)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L75-L88)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L174)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)

## Architecture Overview
The system separates operational OLTP updates from analytical read workloads. OLTP uses row-level and table-level locking with transactional procedures. Data warehouse loads use ETL procedures and aggregate tables to minimize write contention and improve read performance.

```mermaid
graph TB
APP["Application Layer"]
OLTP["OLTP Transactions<br/>locking_strategies.sql<br/>transaction_examples.sql"]
DW["Data Warehouse ETL<br/>star_schema_design.sql"]
APP --> OLTP
OLTP --> DW
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

## Detailed Component Analysis

### Row-Level Locking: SELECT FOR UPDATE and SELECT FOR SHARE
- SELECT FOR UPDATE: Locks specific rows exclusively for update, preventing other transactions from modifying them until the lock is released.
- SELECT FOR SHARE: Allows concurrent reads but blocks writes, ensuring consistency during reporting.

```mermaid
sequenceDiagram
participant T1 as "Transaction 1"
participant T2 as "Transaction 2"
participant DB as "Database"
T1->>DB : "SELECT ... FOR UPDATE"
DB-->>T1 : "Row lock acquired"
T1->>DB : "UPDATE row"
DB-->>T1 : "Update committed"
T1->>DB : "Release lock"
T2->>DB : "SELECT ... FOR SHARE"
DB-->>T2 : "Shared lock acquired"
T2->>DB : "Read data"
T2->>DB : "Release lock"
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L28)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L28)

### Optimistic Locking with Version Column
- Adds a version column to track updates.
- Uses a stored procedure to update only if the version matches the expected value.
- On mismatch, signals an error prompting the client to retry.

```mermaid
flowchart TD
Start(["Start Optimistic Update"]) --> GetVersion["Get current version"]
GetVersion --> AttemptUpdate["Attempt UPDATE with WHERE version = expected"]
AttemptUpdate --> RowsUpdated{"Rows affected?"}
RowsUpdated --> |Yes| Commit["Commit transaction"]
RowsUpdated --> |No| Rollback["Rollback transaction"]
Rollback --> SignalError["Signal conflict to client"]
Commit --> End(["End"])
SignalError --> End
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L69)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L69)

### Table-Level Locking: READ and WRITE
- READ lock: Blocks writes, allows reads; suitable for report generation.
- WRITE lock: Exclusive access for bulk imports or maintenance.

```mermaid
sequenceDiagram
participant App as "Application"
participant DB as "Database"
App->>DB : "LOCK TABLES ... READ"
App->>DB : "Perform SELECTs"
App->>DB : "UNLOCK TABLES"
App->>DB : "LOCK TABLES ... WRITE"
App->>DB : "Perform INSERT/UPDATE/DELETE"
App->>DB : "UNLOCK TABLES"
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L75-L88)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L75-L88)

### Deadlock Prevention and Timeout Handling
- Consistent lock ordering across tables prevents circular waits.
- Session-level lock wait timeout avoids indefinite blocking.
- Explicit error handlers roll back on exceptions and rethrow errors.

```mermaid
flowchart TD
Start(["Begin Transaction"]) --> OrderLocks["Lock in consistent order:<br/>Location → Weather → Accident → Vehicle → Person"]
OrderLocks --> PerformUpdates["Perform updates"]
PerformUpdates --> CommitOrRollback{"Commit or error?"}
CommitOrRollback --> |Commit| Commit["COMMIT"]
CommitOrRollback --> |Error| Rollback["ROLLBACK"]
Rollback --> End(["End"])
Commit --> End
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)

### Isolation Levels and Impact
- READ UNCOMMITTED: Dirty reads allowed; fastest but least consistent.
- READ COMMITTED: Default for many systems; prevents dirty reads.
- REPEATABLE READ: Default for MySQL InnoDB; prevents dirty and non-repeatable reads; phantom reads possible.
- SERIALIZABLE: Strictest; prevents all anomalies by locking ranges.

```mermaid
sequenceDiagram
participant App as "Application"
participant DB as "Database"
App->>DB : "SET SESSION TRANSACTION ISOLATION LEVEL ..."
App->>DB : "START TRANSACTION"
App->>DB : "SELECT ... WHERE condition"
DB-->>App : "Result set"
App->>DB : "SELECT ... WHERE same condition"
DB-->>App : "Same result (repeatable)"
App->>DB : "COMMIT"
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L174)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L174)

### Concurrent Update Handling
- Stored procedures encapsulate atomic updates to counters and related statistics.
- Error handlers ensure rollback on failures.

```mermaid
sequenceDiagram
participant App as "Application"
participant Proc as "IncrementAccidentCounter"
participant DB as "Database"
App->>Proc : "Call with parameters"
Proc->>DB : "START TRANSACTION"
Proc->>DB : "UPDATE counters"
Proc->>DB : "COMMIT or ROLLBACK on error"
Proc-->>App : "Result"
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L180-L210)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L180-L210)

### Gap Locking Prevention
- Unique indexes on report numbers reduce gap locking and improve concurrency for inserts.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L216-L221)

### Monitoring Lock Waits and Lock Status
- Queries against information_schema.innodb_locks and information_schema.innodb_lock_waits help diagnose contention and deadlocks.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Transaction Procedures: Atomicity and Savepoints
- Procedures demonstrate atomic inserts, cascading deletes, and partial rollbacks using savepoints.

```mermaid
sequenceDiagram
participant App as "Application"
participant Proc as "RegisterAccident"
participant DB as "Database"
App->>Proc : "Call with parameters"
Proc->>DB : "START TRANSACTION"
Proc->>DB : "INSERT Location"
Proc->>DB : "INSERT Weather"
Proc->>DB : "INSERT Accident"
Proc->>DB : "COMMIT"
Proc-->>App : "new_accident_id"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)

## Dependency Analysis
- OLTP tables define primary and foreign keys; these influence lock granularity and deadlock risk.
- ETL procedures depend on current dimension keys and fact tables; they should avoid long-held row locks.
- Sample data supports testing of concurrency patterns and lock contention scenarios.

```mermaid
erDiagram
LOCATION {
int location_id PK
decimal latitude
decimal longitude
varchar road_name
varchar city
}
WEATHER {
int weather_id PK
datetime observed_at
decimal latitude
decimal longitude
decimal temp_c
}
ACCIDENT {
int accident_id PK
varchar report_no UK
datetime occurred_at
int location_id FK
int weather_id FK
int num_vehicles
int num_injured
int num_fatalities
}
VEHICLE {
int vehicle_id PK
int accident_id FK
varchar vehicle_type
}
PERSON {
int person_id PK
int accident_id FK
varchar role
}
LOCATION ||--o{ ACCIDENT : "has"
WEATHER ||--o{ ACCIDENT : "has"
ACCIDENT ||--o{ VEHICLE : "involves"
ACCIDENT ||--o{ PERSON : "involves"
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

## Performance Considerations
- Keep transactions short to minimize lock duration.
- Access tables in a consistent order to prevent deadlocks.
- Use appropriate isolation levels for workload characteristics.
- Indexes reduce lock contention and improve concurrency.
- Prefer optimistic locking for low-conflict scenarios.
- Configure lock wait timeouts to avoid indefinite blocking.
- Monitor lock waits and adjust strategies accordingly.
- Separate OLTP write operations from heavy read analytics via the data warehouse.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common concurrency problems and resolutions:
- Deadlocks: Ensure consistent lock ordering and handle errors in application code.
- Lock timeouts: Adjust session-level lock wait timeout and shorten transactions.
- Contention on hotspots: Use optimistic locking, indexes, and consider partitioning or sharding.
- Long-running transactions: Break into smaller units and commit promptly.
- Monitoring: Use information_schema queries to identify blocking and waiting transactions.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The Road Accident Analysis System implements robust concurrency controls combining row-level and table-level locking, optimistic locking, strict deadlock prevention, configurable isolation levels, and monitoring capabilities. By applying these strategies consistently—short transactions, ordered locks, appropriate isolation levels, and proactive monitoring—the system achieves reliable data consistency and predictable performance across OLTP and analytics workloads.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Practical Examples Index
- Row-level locks for updates and reads:
  - [Select for update](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L19)
  - [Select for share](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L21-L28)
- Optimistic locking:
  - [Version column and procedure](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L69)
- Table-level locks:
  - [Read locks for reporting](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L75-L81)
  - [Write locks for bulk import](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L83-L88)
- Deadlock prevention:
  - [Consistent lock ordering](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
  - [Timeout configuration](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)
- Isolation levels:
  - [Demonstrations](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L174)
- Concurrent updates:
  - [Counter increment procedure](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L180-L210)
- Gap locking prevention:
  - [Unique index on report_no](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L216-L221)
- Monitoring:
  - [Lock waits](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L236)
  - [Lock status](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L238-L246)
- Transaction examples:
  - [Register accident](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
  - [Add vehicle](file://road-accident-analysis/database/transactions/transaction_examples.sql#L69-L98)
  - [Add person](file://road-accident-analysis/database/transactions/transaction_examples.sql#L106-L142)
  - [Delete accident](file://road-accident-analysis/database/transactions/transaction_examples.sql#L150-L175)
  - [Update severity with audit](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)
  - [Batch import](file://road-accident-analysis/database/transactions/transaction_examples.sql#L224-L260)
- Data warehouse ETL:
  - [Load fact accidents](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)
- Sample data:
  - [Insertions and verification](file://road-accident-analysis/scripts/sample_data.sql#L11-L109)