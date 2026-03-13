# Deadlock Prevention

<cite>
**Referenced Files in This Document**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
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

## Introduction
This document focuses on deadlock prevention strategies in the Road Accident Analysis System. It explains consistent lock ordering, deadlock detection and monitoring, timeout configurations, and practical transaction designs that avoid deadlocks. It also provides concrete examples from the codebase and guidance for troubleshooting and resolving deadlocks in production.

## Project Structure
The repository organizes concurrency control, transaction examples, schema definitions, and data warehouse design under dedicated folders. The key areas relevant to deadlock prevention are:
- Concurrency control and locking strategies
- Transaction examples and stored procedures
- Database schema and foreign key relationships
- Data warehouse star schema and ETL procedures
- Sample data and normalization analysis

```mermaid
graph TB
subgraph "Concurrency Control"
L1["locking_strategies.sql"]
end
subgraph "Transactions"
T1["transaction_examples.sql"]
end
subgraph "Schema"
S1["01_create_database.sql"]
end
subgraph "Data Warehouse"
D1["star_schema_design.sql"]
end
subgraph "Supporting Docs"
N1["normalization_analysis.md"]
E1["er_diagram.mmd"]
SD["sample_data.sql"]
end
L1 --> S1
T1 --> S1
D1 --> S1
N1 --> S1
E1 --> S1
SD --> S1
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

## Core Components
- Consistent lock ordering procedure to prevent circular waits
- Timeout configuration for lock waits
- Deadlock detection and monitoring queries
- Transaction examples that demonstrate safe patterns
- Schema and foreign key relationships that influence lock acquisition order

Key implementation references:
- Consistent lock ordering procedure and timeout configuration
- Deadlock detection queries
- Transaction examples with structured commit/rollback and error handling
- Schema definitions and foreign keys that define table access order

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L138)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L28-L62)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)

## Architecture Overview
The system’s relational model defines a clear hierarchy of entities and relationships. Deadlocks commonly occur when concurrent transactions acquire locks on the same set of tables in different orders. The consistent lock ordering strategy ensures all transactions lock tables in a fixed order, eliminating cycles.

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

## Detailed Component Analysis

### Consistent Lock Ordering Procedure
- Purpose: Prevent circular waits by enforcing a global lock order across all transactions.
- Strategy: Always lock tables in the order: Location → Weather → Accident → Vehicle → Person.
- Implementation: The stored procedure demonstrates acquiring row-level locks in a consistent order and committing only after all required rows are locked.

Practical example references:
- Consistent lock ordering procedure definition and usage
- Example of locking Location, Weather, Accident, Vehicle, and Person in order

Impact:
- Eliminates the possibility of transactions forming cycles that lead to deadlocks.
- Reduces contention by minimizing overlapping lock acquisitions.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L131)

### Timeout Configuration for Lock Waits
- Purpose: Prevent indefinite blocking and ensure system responsiveness under contention.
- Configuration: Sets the session-level lock wait timeout to a bounded value.
- Effect: Transactions fail fast when they cannot acquire a lock within the configured time, allowing applications to retry or notify users.

Practical example references:
- Session-level lock wait timeout setting

Impact:
- Limits worst-case latency for blocked operations.
- Encourages application-level retry logic and user feedback.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)

### Deadlock Detection and Monitoring
- Purpose: Identify and diagnose deadlocks quickly to minimize downtime and improve resolution.
- Mechanism: Uses information schema views to inspect current lock waits and lock status.
- Queries: Provide insight into waiting and blocking transactions, along with lock metadata.

Practical example references:
- Lock waits inspection query
- Lock status inspection query

Impact:
- Enables proactive monitoring and rapid incident response.
- Supports root cause analysis by exposing blocking chains.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Transaction Design Patterns That Prevent Deadlocks
- Atomicity: Use stored procedures to group related operations within a single transaction.
- Error Handling: Rollback on exceptions and rethrow to the caller for application-level handling.
- Short Transactions: Keep transaction duration minimal to reduce lock contention.
- Controlled Updates: Use targeted updates and selective locking (e.g., SELECT ... FOR UPDATE) only when necessary.

Practical example references:
- Registering a new accident with cascaded inserts and commits
- Adding a vehicle to an accident with coordinated updates
- Adding a person to an accident with conditional statistics updates
- Deleting an accident with cascade cleanup
- Using savepoints for partial rollbacks

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L98)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L108-L141)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L152-L174)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

### Maintaining Consistent Table Access Order
- Importance: Ensures no two transactions can form a cycle of lock requests.
- Schema Influence: Foreign keys define the logical order of related entities, aligning with the consistent lock order.
- Practical Guidance: Always lock parent entities before children and follow the established order.

Evidence from schema:
- Foreign keys establish parent-child relationships that inform lock ordering.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L96)

### Gap Locking Prevention for High Concurrency
- Strategy: Use unique indexes to encourage record locks instead of gap locks, reducing lock granularity for inserts.
- Benefit: Improves concurrency for high-volume insert scenarios.

Practical example references:
- Unique index creation for report numbers

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L219-L221)

### Isolation Levels and Their Impact on Deadlocks
- Explanation: Different isolation levels affect locking behavior and phantom reads, indirectly influencing deadlock likelihood.
- Guidance: Choose the lowest isolation level that satisfies correctness and performance requirements.

Practical example references:
- Demonstrations of various isolation levels

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L141-L175)

### Data Warehouse Considerations
- Star Schema: Separates operational OLTP from reporting OLAP, reducing contention between transactional updates and analytical queries.
- ETL Procedures: Batch loading into the data warehouse minimizes ongoing lock conflicts in the operational system.

Practical example references:
- Star schema design and ETL procedures

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Dependency Analysis
The following diagram shows how deadlock prevention components depend on schema and transaction design:

```mermaid
graph LR
CONS["Consistent Lock Ordering<br/>locking_strategies.sql"] --> SCHEMA["Schema & FKs<br/>01_create_database.sql"]
TIMEOUT["Lock Wait Timeout<br/>locking_strategies.sql"] --> CONS
MONITOR["Deadlock Monitoring<br/>locking_strategies.sql"] --> CONS
TXNS["Transaction Patterns<br/>transaction_examples.sql"] --> SCHEMA
DW["Star Schema & ETL<br/>star_schema_design.sql"] --> TXNS
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L138)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L289-L320)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L138)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L289-L320)

## Performance Considerations
- Keep transactions short to minimize lock holding time.
- Use appropriate isolation levels to balance correctness and concurrency.
- Ensure indexes support efficient locking and reduce unnecessary lock granularity.
- Separate OLTP and OLAP workloads to reduce contention.
- Monitor lock waits and adjust timeouts based on workload characteristics.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide

### Detecting Deadlocks
- Use the provided monitoring queries to identify waiting and blocking transactions.
- Inspect lock status to understand which resources are contested.

References:
- Lock waits inspection query
- Lock status inspection query

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Resolving Deadlocks in Production
- Fail Fast: Respect the configured lock wait timeout and fail transactions that cannot acquire locks within the allowed time.
- Retry Logic: Implement exponential backoff in application code to retry failed transactions.
- Application-Level Handling: Catch deadlock errors and surface user-friendly messages.
- Review Transaction Scope: Ensure transactions remain small and focused.

References:
- Timeout configuration
- Transaction examples with error handling and rollback

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L138)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L32-L36)

### Preventing Future Deadlocks
- Enforce consistent lock ordering across all application code paths.
- Avoid long-running transactions and interactive prompts inside transactions.
- Use optimistic locking for low-conflict scenarios when appropriate.
- Monitor and tune isolation levels and indexes.

References:
- Consistent lock ordering procedure
- Best practices summary

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L249-L263)

## Conclusion
Deadlock prevention in the Road Accident Analysis System relies on consistent lock ordering, bounded lock wait timeouts, robust transaction design, and proactive monitoring. By adhering to the established lock order, configuring appropriate timeouts, and following the transaction patterns demonstrated in the codebase, the system can maintain high concurrency while minimizing deadlock risk. Regular monitoring and disciplined application-level retry logic further strengthen resilience in production environments.