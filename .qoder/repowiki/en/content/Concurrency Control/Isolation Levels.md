# Isolation Levels

<cite>
**Referenced Files in This Document**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
This document explains transaction isolation levels in the Road Accident Analysis System and how they apply to the integrated OLTP schema and analytics pipeline. It covers READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ, and SERIALIZABLE, detailing their behaviors, risks (dirty reads, non-repeatable reads, phantom reads), and performance and concurrency impacts. It also documents the default MySQL InnoDB behavior and provides practical guidance for configuring isolation levels to optimize system performance across operational, reporting, and analytical workloads.

## Project Structure
The repository organizes isolation-related materials across OLTP transaction examples, concurrency control demonstrations, and a data warehouse design that supports analytical queries. The OLTP schema defines the core entities and relationships used in transaction examples and locking strategies.

```mermaid
graph TB
subgraph "OLTP Schema"
ACC["Accident"]
LOC["Location"]
WEATHER["Weather"]
VEHICLE["Vehicle"]
PERSON["Person"]
end
subgraph "Concurrency & Transactions"
TX_EX["Transaction Examples"]
LOCKS["Locking Strategies"]
end
subgraph "Data Warehouse"
DW["Star Schema"]
FACT["FactAccident"]
DIMS["Dimensions"]
end
ACC --> LOC
ACC --> WEATHER
ACC < --> VEHICLE
ACC < --> PERSON
TX_EX --> ACC
TX_EX --> VEHICLE
TX_EX --> PERSON
LOCKS --> ACC
LOCKS --> VEHICLE
LOCKS --> PERSON
DW --> FACT
FACT --> DIMS
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
- OLTP Entities and Relationships:
  - Accident, Location, Weather, Vehicle, Person define the core domain model and foreign key relationships used in transaction examples and locking strategies.
- Transaction Examples:
  - Procedures demonstrate atomicity, error handling, savepoints, and batch operations across related entities.
- Locking Strategies:
  - Pessimistic locking (SELECT ... FOR UPDATE/SHARE), optimistic locking with versioning, table locks, consistent ordering, and gap lock prevention are demonstrated.
- Data Warehouse:
  - Star schema with dimensional tables and a fact table designed for analytical queries, distinct from OLTP transaction isolation concerns.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

## Architecture Overview
The system separates OLTP transaction processing from analytics. Isolation levels primarily affect OLTP operations. The data warehouse is populated via ETL procedures and used for reporting and analytics.

```mermaid
sequenceDiagram
participant APP as "Application"
participant TX as "Transaction Layer"
participant DB as "MySQL InnoDB"
participant DW as "Data Warehouse"
APP->>TX : "Begin transaction"
TX->>DB : "Set isolation level"
TX->>DB : "Execute OLTP operations"
DB-->>TX : "Results"
TX-->>APP : "Commit or rollback"
APP->>DW : "ETL load"
DW-->>APP : "Analytics results"
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L174)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

## Detailed Component Analysis

### Isolation Levels Overview
- Default behavior:
  - MySQL InnoDB defaults to REPEATABLE READ. This is demonstrated by setting the session isolation level to REPEATABLE READ at the end of the isolation demonstrations.
- READ UNCOMMITTED:
  - Allows dirty reads: reading uncommitted changes from other transactions.
  - Risk: Non-repeatable reads and phantom reads are possible depending on query patterns.
- READ COMMITTED:
  - Ensures reads reflect committed data only; prevents dirty reads.
  - Still allows non-repeatable reads and phantom reads under typical usage.
- REPEATABLE READ:
  - Ensures consistent reads within a transaction; prevents dirty and non-repeatable reads.
  - Phantom reads are still possible because InnoDB uses gap locks conservatively; range scans can observe newly inserted rows by other transactions.
- SERIALIZABLE:
  - Strictest isolation; prevents dirty, non-repeatable, and phantom reads.
  - Achieved by placing range locks on qualifying rows and gaps; can significantly reduce concurrency.

Practical examples in the codebase:
- Isolation demonstrations show explicit session-level isolation settings and representative queries.
- Range locks are illustrated by a query that locks a range under SERIALIZABLE.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L174)

#### READ UNCOMMITTED
- Behavior:
  - Dirty reads are permitted; uncommitted changes can be seen by other transactions.
- Impact:
  - Highest concurrency and lowest latency for reads.
  - Risk of reading inconsistent or rolled-back data.
- Use cases:
  - Very high-throughput read-only analytics where occasional inconsistency is acceptable.
- Operational guidance:
  - Not recommended for financial or regulatory reporting.
  - Use only for temporary diagnostics or exploratory reads.

#### READ COMMITTED
- Behavior:
  - Reads reflect committed data; prevents dirty reads.
  - Non-repeatable reads and phantom reads remain possible.
- Impact:
  - Better consistency than READ UNCOMMITTED.
  - Moderate performance impact; improved concurrency compared to REPEATABLE READ.
- Use cases:
  - Interactive dashboards and operational reporting where fresh committed data is desired.
- Operational guidance:
  - Suitable default for many OLTP applications; aligns with many MySQL defaults.

#### REPEATABLE READ
- Behavior:
  - Prevents dirty and non-repeatable reads within a transaction.
  - Phantom reads are still possible due to gap locks; range scans can observe new rows.
- Impact:
  - Stronger consistency guarantees than READ COMMITTED.
  - Reduced concurrency due to row and gap locks.
- Use cases:
  - Financial reconciliation, audit-sensitive operations, and batch jobs requiring repeatable reads.
- Operational guidance:
  - Default for MySQL InnoDB; aligns with the demonstration resetting to REPEATABLE READ.

#### SERIALIZABLE
- Behavior:
  - Prevents dirty, non-repeatable, and phantom reads.
  - Uses range locks to serialize access to qualifying rows and gaps.
- Impact:
  - Lowest concurrency; highest risk of deadlocks and lock waits.
  - Highest consistency guarantees.
- Use cases:
  - Regulatory reporting, legal audits, and highly sensitive financial reconciliations.
- Operational guidance:
  - Use only when strict correctness is paramount; pair with careful deadlock handling and timeouts.

### Practical Examples and Risks

#### Dirty Reads (READ UNCOMMITTED)
- Scenario:
  - Transaction A updates a row but does not commit.
  - Transaction B (at READ UNCOMMITTED) reads the uncommitted value.
- Risk:
  - If Transaction A rolls back, Transaction B’s read becomes invalid.
- Mitigation:
  - Avoid READ UNCOMMITTED for production OLTP; use READ COMMITTED or higher.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L149)

#### Non-Repeatable Reads (READ COMMITTED vs REPEATABLE READ)
- Scenario:
  - Transaction A reads a row.
  - Transaction B updates and commits the row.
  - Transaction A re-reads the same row and sees a different value.
- Risk:
  - Inconsistent state within a single transaction.
- Mitigation:
  - Use REPEATABLE READ or SERIALIZABLE to prevent non-repeatable reads within a transaction.
  - For READ COMMITTED, design application logic to handle potential changes.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L151-L164)

#### Phantom Reads (REPEATABLE READ vs SERIALIZABLE)
- Scenario:
  - Transaction A performs a range scan.
  - Transaction B inserts a new row that matches the range and commits.
  - Transaction A repeats the range scan and observes the new row.
- Risk:
  - Inconsistent cardinality within a transaction.
- Mitigation:
  - Use SERIALIZABLE to lock the range and prevent insertions.
  - Alternatively, accept the risk and design around it for READ COMMITTED or REPEATABLE READ.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L158-L171)

#### Range Locks (SERIALIZABLE)
- Behavior:
  - SERIALIZABLE places range locks on qualifying rows and gaps.
- Impact:
  - Blocks concurrent insertions that would affect the range.
- Use cases:
  - Scans that must remain stable for the duration of a transaction.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L166-L171)

### Transaction Examples and Isolation
- Atomicity and error handling:
  - Procedures wrap related DML operations in transactions and roll back on errors.
- Savepoints:
  - Used to partially roll back within a transaction when constraints are violated.
- Batch operations:
  - Demonstrate handling multiple inserts with error counting and controlled rollbacks.

These examples illustrate the importance of isolation levels when coordinating concurrent access to shared data.

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L279)

### Locking Strategies and Isolation
- Pessimistic locking:
  - SELECT ... FOR UPDATE and SELECT ... FOR SHARE are used to coordinate concurrent access.
- Optimistic locking:
  - Version column updates with conditional checks prevent lost updates.
- Table-level locks:
  - LOCK TABLES for exclusive or shared access during maintenance or bulk operations.
- Consistent lock ordering:
  - Prevents deadlocks by acquiring locks in a fixed order.
- Gap lock prevention:
  - Unique indexes reduce gap locks for insert-heavy scenarios.

These strategies complement isolation levels to manage concurrency effectively.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L216-L221)

## Dependency Analysis
- OLTP Entities:
  - Accident depends on Location and Weather via foreign keys; Vehicle and Person depend on Accident.
- Transaction Layer:
  - Procedures operate across these entities, relying on foreign key constraints and indexes.
- Concurrency Controls:
  - Locking strategies depend on primary and foreign keys, and index usage.
- Data Warehouse:
  - ETL loads FactAccident from OLTP tables; analytics queries operate on dimensional tables.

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
varchar weather_desc
}
ACCIDENT {
int accident_id PK
varchar report_no UK
datetime occurred_at
int location_id FK
int weather_id FK
varchar severity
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
- READ UNCOMMITTED:
  - Best performance for reads; worst consistency.
- READ COMMITTED:
  - Balanced performance and consistency; good default for many OLTP apps.
- REPEATABLE READ:
  - Slightly lower concurrency due to row and gap locks; default for InnoDB.
- SERIALIZABLE:
  - Lowest concurrency and highest risk of deadlocks; highest consistency.

Guidance:
- Prefer READ COMMITTED or REPEATABLE READ for OLTP operations.
- Use SERIALIZABLE only when strict correctness is required and deadlocks are mitigated.
- Combine appropriate isolation levels with indexing, consistent lock ordering, and optimistic locking to improve throughput.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common symptoms and remedies:
- Dirty reads:
  - Cause: READ UNCOMMITTED.
  - Remedy: Raise isolation level to READ COMMITTED or higher.
- Non-repeatable reads:
  - Cause: READ COMMITTED; repeated reads see committed changes.
  - Remedy: Use REPEATABLE READ or SERIALIZABLE; or redesign application logic.
- Phantom reads:
  - Cause: REPEATABLE READ range scans; SERIALIZABLE required to prevent.
  - Remedy: Use SERIALIZABLE or accept the risk for READ COMMITTED.
- Deadlocks:
  - Cause: Conflicting lock acquisition orders.
  - Remedy: Enforce consistent lock ordering; set lock wait timeouts; handle deadlocks in application code.
- Excessive lock waits:
  - Cause: Long-running transactions or missing indexes.
  - Remedy: Shorten transactions; add indexes; consider optimistic locking.

Operational tools and checks:
- Monitor lock waits and current locks using information_schema views.
- Configure lock wait timeouts to avoid indefinite blocking.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
Isolation levels are a critical factor in balancing consistency, performance, and concurrency in the Road Accident Analysis System. The default MySQL InnoDB behavior (REPEATABLE READ) offers a strong baseline for most OLTP operations. READ UNCOMMITTED should be avoided for production unless absolutely necessary. READ COMMITTED is suitable for interactive dashboards and operational reporting. REPEATABLE READ is ideal for most OLTP tasks, while SERIALIZABLE is reserved for strict correctness scenarios. Pair isolation choices with robust locking strategies, consistent ordering, and monitoring to achieve optimal system performance.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Appendix A: Default MySQL InnoDB Behavior
- Default isolation level for InnoDB is REPEATABLE READ.
- Demonstrated by resetting the session to REPEATABLE READ after isolation examples.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L173-L174)

### Appendix B: Operational Guidance by Workload
- Operational data entry and updates:
  - Use READ COMMITTED or REPEATABLE READ; keep transactions short.
- Reporting and dashboards:
  - READ COMMITTED often sufficient; consider snapshot isolation if supported by your MySQL version.
- Analytical queries:
  - Use the data warehouse (star schema) for heavy aggregations; avoid OLTP isolation pitfalls here.
- Batch reconciliation and audits:
  - Use SERIALIZABLE with careful deadlock handling and timeouts.

[No sources needed since this section provides general guidance]

### Appendix C: Supporting Schema and Sample Data
- Core entities and relationships support transaction examples and locking strategies.
- Sample data enables testing isolation behaviors and lock interactions.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)