# Locking Strategies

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
This document explains locking strategies implemented in the Integrated Road Accident Analysis System, focusing on:
- Pessimistic locking with SELECT FOR UPDATE and SELECT FOR SHARE
- Optimistic locking with version columns
- Table-level locking with READ/WRITE locks
- Deadlock prevention, isolation levels, and monitoring
- Practical examples for accident data updates, report generation, and bulk imports

The goal is to help developers select the right locking approach for different operational scenarios while understanding performance implications and trade-offs.

## Project Structure
The locking strategies are implemented across several database scripts:
- Concurrency control and deadlock prevention: locking_strategies.sql
- Transaction examples and procedures: transaction_examples.sql
- Core OLTP schema: 01_create_database.sql
- Data warehouse star schema: star_schema_design.sql
- Sample data for testing: sample_data.sql

```mermaid
graph TB
subgraph "Concurrency Control"
LCK["locking_strategies.sql"]
end
subgraph "Transactions"
TXN["transaction_examples.sql"]
end
subgraph "Schema"
SCHEMA["01_create_database.sql"]
end
subgraph "Data Warehouse"
DW["star_schema_design.sql"]
end
subgraph "Sample Data"
SD["sample_data.sql"]
end
LCK --> SCHEMA
TXN --> SCHEMA
DW --> SCHEMA
SD --> SCHEMA
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

## Core Components
- Pessimistic locking with SELECT FOR UPDATE and SELECT FOR SHARE
- Optimistic locking with a version column and stored procedures
- Table-level locks using LOCK TABLES with READ and WRITE modes
- Deadlock prevention via consistent lock ordering and timeouts
- Isolation level demonstrations and monitoring queries
- Transaction examples for accident registration, updates, and batch imports

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L28)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L75-L88)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L174)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L69-L98)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L106-L143)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L150-L176)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L224-L261)

## Architecture Overview
The system separates OLTP operations (real-time updates) from reporting and analytics via a data warehouse. Locking strategies are applied differently depending on whether the operation targets OLTP tables (with row-level or table-level locks) or the data warehouse (typically read-only operations).

```mermaid
graph TB
APP["Application Layer"]
OLTP["OLTP Tables<br/>Accident, Location, Weather, Vehicle, Person"]
DW["Data Warehouse Tables<br/>FactAccident, Dim*, Aggregates"]
APP --> OLTP
APP --> DW
subgraph "OLTP Locking"
PESS["Pessimistic: SELECT FOR UPDATE / FOR SHARE"]
OPT["Optimistic: Version Column"]
TAB["Table-level: LOCK TABLES READ/WRITE"]
end
OLTP --> PESS
OLTP --> OPT
OLTP --> TAB
subgraph "DW Access"
READONLY["Read-only queries"]
end
APP --> READONLY
READONLY --> DW
```

[No sources needed since this diagram shows conceptual workflow, not actual code structure]

## Detailed Component Analysis

### Pessimistic Locking: SELECT FOR UPDATE and SELECT FOR SHARE
- SELECT FOR UPDATE: Locks selected rows exclusively, preventing other transactions from updating or deleting them until the lock is released. Used for safe updates to accident records.
- SELECT FOR SHARE: Allows concurrent reads but blocks writes, ensuring consistency during report generation.

Implementation patterns:
- Row-level locking for targeted updates to minimize contention.
- Shared mode for read-heavy report queries to prevent writers from interfering.

Practical examples:
- Lock a specific accident record for update before modifying severity or counts.
- Lock a set of recent accidents for share during weekly report generation.

Trade-offs:
- Pros: Strong consistency guarantees; prevents lost updates.
- Cons: Can increase contention and reduce concurrency; risk of deadlocks if not ordered consistently.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L19)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L21-L28)

### Optimistic Locking with Version Columns
- Adds a version integer column to the Accident table.
- Uses a stored procedure to atomically update the row and increment the version only if no other transaction changed it since it was last read.
- Returns a conflict signal if the update fails due to concurrent modification.

Implementation patterns:
- Ideal for low-conflict scenarios where readers frequently access data and writers are infrequent.
- Requires application-side retry logic to handle conflicts.

Practical examples:
- Update accident severity with version-based conflict detection.
- Increment counters (vehicles, injured, fatalities) using atomic updates.

Trade-offs:
- Pros: Better concurrency under low contention; avoids long-held locks.
- Cons: Requires retries; potential for repeated failures under high contention.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L35)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L40-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L180-L210)

### Table-Level Locking: READ and WRITE Locks
- READ locks: Allow concurrent reads but block writes; suitable for report generation.
- WRITE locks: Exclusive access for bulk imports or maintenance tasks.

Implementation patterns:
- Use LOCK TABLES at the beginning of a session and UNLOCK TABLES at the end.
- Combine with transactions for safety when performing multiple operations.

Practical examples:
- Generate reports by locking relevant tables in READ mode.
- Perform bulk imports by locking target tables in WRITE mode.

Trade-offs:
- Pros: Predictable performance for large batches; simple to implement.
- Cons: Blocks all other sessions; higher risk of contention and downtime.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L75-L81)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L83-L88)

### Deadlock Prevention and Consistent Lock Ordering
- Always lock tables in a consistent order to prevent circular waits.
- Set a reasonable lock wait timeout to avoid indefinite blocking.
- Use consistent lock ordering across procedures that touch multiple tables.

Practical examples:
- A stored procedure demonstrates consistent ordering across Location, Weather, Accident, Vehicle, and Person tables.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)

### Isolation Levels and Gap Locking
- Demonstrates READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ, and SERIALIZABLE.
- SERIALIZABLE can place range locks, potentially increasing lock contention.
- Gap locking can be mitigated by using unique indexes to prefer record locks.

Practical examples:
- Switching isolation levels for different analytical needs.
- Adding a unique index on report_no to improve concurrency.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L141-L174)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L213-L221)

### Monitoring Lock Waits
- Queries to inspect current locks and waiting transactions.
- Helps diagnose deadlocks and resolve contention quickly.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Transaction Examples and Operational Scenarios
- Register new accidents atomically across Location, Weather, and Accident.
- Add vehicles and persons to an accident while updating statistics.
- Delete an accident with cascading deletes.
- Update severity with validation and savepoint support.
- Batch import vehicles with error handling.

These examples illustrate when to use row-level locks (SELECT FOR UPDATE) versus table-level locks (LOCK TABLES), and how to structure transactions for reliability.

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L69-L98)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L106-L143)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L150-L176)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L216)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L224-L261)

## Dependency Analysis
The OLTP schema defines the core tables and foreign keys used by locking strategies and transactions. The data warehouse schema provides read-only analytics tables that benefit from table-level locks during ETL and from isolation-level tuning for reporting.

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
varchar weather_desc
}
ACCIDENT {
int accident_id PK
varchar report_no UK
datetime occurred_at
int location_id FK
varchar severity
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
int age
varchar injury_severity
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

## Performance Considerations
- Keep transactions short to reduce lock duration and contention.
- Access tables and rows in a consistent order to prevent deadlocks.
- Use appropriate isolation levels for the workload (e.g., READ COMMITTED for OLTP, SERIALIZABLE for strict consistency).
- Ensure indexes exist to minimize lock scope and improve concurrency.
- Consider optimistic locking for low-conflict scenarios to avoid long-held row locks.
- Set lock wait timeouts to prevent indefinite blocking.
- Monitor lock waits and deadlocks to tune strategies.
- Prefer row-level locks for targeted updates; use table-level locks for bulk operations.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and remedies:
- Deadlocks: Use consistent lock ordering and set lock wait timeouts. Review lock waits with provided monitoring queries.
- Lost updates: Use SELECT FOR UPDATE for exclusive access or optimistic locking with version columns and retry logic.
- Report inconsistencies: Use SELECT FOR SHARE during report generation to prevent concurrent writes.
- Long-running transactions: Break into smaller units and commit promptly.
- Contention spikes: Add indexes, prefer optimistic locking, and avoid holding locks across user interactions.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
Choosing the right locking strategy depends on workload characteristics:
- Use SELECT FOR UPDATE for targeted, short-lived updates requiring strong consistency.
- Use SELECT FOR SHARE for read-heavy report generation to prevent concurrent writes.
- Use optimistic locking with version columns for low-conflict, high-concurrency scenarios.
- Use table-level locks for bulk imports or maintenance windows where exclusive access is acceptable.
- Apply consistent ordering, timeouts, and monitoring to prevent deadlocks and resolve contention.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Practical Selection Guide
- Accident data updates (low contention): Optimistic locking with version columns.
- Real-time updates with moderate contention: SELECT FOR UPDATE with short transactions.
- Report generation: SELECT FOR SHARE or table-level READ locks.
- Bulk imports/maintenance: Table-level WRITE locks.
- High contention and retries acceptable: Optimistic locking with retry loops.

[No sources needed since this section provides general guidance]