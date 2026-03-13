# Transaction Management

<cite>
**Referenced Files in This Document**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
10. [Appendices](#appendices)

## Introduction
This document provides comprehensive documentation for the Road Accident Analysis System’s transaction management and stored procedure architecture. It focuses on:
- Business logic implementation via stored procedures for accident registration, data validation, and transaction rollback mechanisms
- Error handling strategies, savepoint usage, and ACID compliance enforcement
- Transaction flow from accident report submission through data integrity checks to final commit
- Practical examples of stored procedure creation, parameter handling, and exception management
- Transaction isolation levels, deadlock prevention, and performance optimization techniques
- Concurrent access patterns, locking strategies, and transaction monitoring
- Troubleshooting guidance for common transaction-related issues and best practices for maintaining data consistency

## Project Structure
The repository organizes transaction-related assets under a dedicated folder structure:
- Database schema and constraints define the core entities and referential integrity
- Transaction examples demonstrate end-to-end workflows for registering accidents, adding vehicles and persons, updating severity with validation, and deleting cascades
- Concurrency control documents locking strategies, isolation levels, and deadlock prevention
- Data warehouse design supports analytical reporting and ETL procedures
- Sample data and ER diagrams provide realistic datasets and entity relationships

```mermaid
graph TB
subgraph "Core OLTP"
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Transactions"
TX1["RegisterAccident"]
TX2["AddVehicleToAccident"]
TX3["AddPersonToAccident"]
TX4["DeleteAccident"]
TX5["UpdateAccidentSeverity"]
TX6["BatchImportVehicles"]
end
subgraph "Concurrency Control"
LCK["Locking Strategies"]
ISO["Isolation Levels"]
MON["Monitoring"]
end
subgraph "Data Warehouse"
DW["Star Schema"]
ETL["ETL Procedures"]
end
LOC --- ACC
WEA --- ACC
ACC --- VEH
ACC --- PER
TX1 --> LOC
TX1 --> WEA
TX1 --> ACC
TX2 --> VEH
TX2 --> ACC
TX3 --> PER
TX3 --> ACC
TX4 --> PER
TX4 --> VEH
TX4 --> ACC
TX5 --> ACC
LCK --> ACC
ISO --> ACC
MON --> ACC
ACC --> DW
DW --> ETL
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L261)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L263)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L320)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
This section outlines the transactional stored procedures and their roles in enforcing ACID properties and data integrity.

- RegisterAccident: Creates a complete accident record with associated location and weather entries, ensuring atomicity across inserts.
- AddVehicleToAccident: Inserts a vehicle and updates the accident vehicle count atomically.
- AddPersonToAccident: Inserts a person and updates injury statistics based on severity.
- DeleteAccident: Safely removes an accident and all related records via cascade deletion.
- UpdateAccidentSeverity: Updates severity with validation and partial rollback using savepoints.
- BatchImportVehicles: Handles multiple inserts with continue-on-error behavior and transaction rollback on exceptions.

Key transactional patterns:
- Explicit transaction blocks with START TRANSACTION and COMMIT/ROLLBACK
- EXIT HANDLER for automatic rollback on SQLEXCEPTION
- SAVEPOINT for targeted partial rollbacks
- Validation logic embedded within transactions to enforce business rules

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L261)

## Architecture Overview
The transaction architecture integrates OLTP operations with robust error handling and concurrency controls. The following sequence illustrates the end-to-end flow for registering a new accident:

```mermaid
sequenceDiagram
participant Client as "Client Application"
participant Proc as "RegisterAccident"
participant Loc as "Location"
participant Wea as "Weather"
participant Acc as "Accident"
Client->>Proc : "Call RegisterAccident(report_no, occurred_at, coords, details)"
Proc->>Proc : "START TRANSACTION"
Proc->>Loc : "INSERT Location"
Loc-->>Proc : "location_id"
Proc->>Wea : "INSERT Weather"
Wea-->>Proc : "weather_id"
Proc->>Acc : "INSERT Accident (location_id, weather_id)"
Acc-->>Proc : "accident_id"
Proc->>Proc : "COMMIT"
Proc-->>Client : "new_accident_id"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L61)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L72)

## Detailed Component Analysis

### Stored Procedure: RegisterAccident
Purpose:
- Atomically register a new accident with location and weather context.

Implementation highlights:
- Parameter handling for all required fields
- Sequential inserts with ID capture using last-insert identifiers
- Exception handler triggers rollback and rethrow
- Final commit after all inserts succeed

Validation and integrity:
- Unique constraint on report_no enforces uniqueness at the database level
- Foreign keys link Accident to Location and Weather

ACID enforcement:
- Atomicity: All inserts either succeed or rollback
- Consistency: Referential integrity maintained via foreign keys
- Isolation: Controlled by session isolation level
- Durability: Commit persists changes

Practical usage:
- Call the procedure with a unique report number and complete details
- Retrieve the generated accident identifier for downstream operations

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L61)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)

### Stored Procedure: AddVehicleToAccident
Purpose:
- Add a vehicle to an existing accident and update the vehicle count atomically.

Processing logic:
- Insert vehicle record linked to the accident
- Update the accident’s vehicle counter
- Rollback on any failure; commit on success

Validation:
- Relies on referential integrity for foreign key linking

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L98)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L78-L87)

### Stored Procedure: AddPersonToAccident
Purpose:
- Add a person to an existing accident and update injury statistics based on severity.

Processing logic:
- Insert person record linked to the accident
- Conditional update of injury counts depending on injury severity
- Rollback on any failure; commit on success

Validation:
- Enforces business rules via conditional logic within the transaction

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L108-L141)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L93-L102)

### Stored Procedure: DeleteAccident
Purpose:
- Safely remove an accident and all related records.

Processing logic:
- Delete related Person records (cascade)
- Delete related Vehicle records (cascade)
- Delete the Accident record
- Commit on success; rollback on failure

Validation:
- Cascading deletes ensure referential integrity is preserved

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L152-L174)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L118-L126)

### Stored Procedure: UpdateAccidentSeverity
Purpose:
- Update severity with validation and partial rollback capability.

Processing logic:
- Start transaction and set a savepoint
- Update severity
- Validate business rule: fatal accidents require at least one fatality
- Rollback to savepoint if validation fails
- Commit otherwise

Savepoint usage:
- Enables partial rollback without aborting the entire transaction

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

### Stored Procedure: BatchImportVehicles
Purpose:
- Handle multiple inserts with continue-on-error behavior.

Processing logic:
- Declare continue handler for SQLEXCEPTION
- Attempt batch insert
- Track errors and rollback on exception
- Return status indicating success or failure

Use cases:
- Bulk ingestion scenarios where individual failures should not halt the entire batch

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L226-L259)

### Concurrency Control and Locking Strategies
Pessimistic locking:
- SELECT ... FOR UPDATE locks rows for exclusive access
- SELECT ... FOR SHARE allows reads but blocks writes

Optimistic locking:
- Version column pattern prevents lost updates
- Compare-and-swap semantics with rollback on conflict

Table-level locking:
- READ/WRITE locks for bulk operations and report generation

Deadlock prevention:
- Consistent lock ordering across tables
- Session-level lock wait timeout configuration

Isolation levels:
- Demonstrations of READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ, and SERIALIZABLE
- Guidance on choosing appropriate isolation for use cases

Monitoring:
- Queries to inspect lock waits and current locks
- Best practices summary for concurrency tuning

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L263)

### Data Warehouse and ETL
Star schema design:
- Dimension tables for time, location, weather, vehicle, person, and accident types
- Fact table aggregates measures and links to dimensions
- Bridge tables support many-to-many relationships

ETL procedures:
- Populate dimension tables with derived attributes
- Load fact table from OLTP with joins to dimension tables
- Indexes and aggregate tables optimize analytical queries

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L320)

## Dependency Analysis
Entity relationships and constraints:
- Accident references Location and Weather via foreign keys
- Vehicle and Person reference Accident with cascade delete/update
- Unique index on Accident.report_no ensures uniqueness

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

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)

## Performance Considerations
- Keep transactions short to minimize lock duration and contention
- Access tables in a consistent order to prevent deadlocks
- Use indexes on frequently queried columns to reduce lock granularity
- Prefer optimistic locking for low-conflict scenarios
- Configure lock wait timeouts to avoid indefinite blocking
- Monitor lock waits and adjust isolation levels for analytical vs operational workloads
- Use batch operations judiciously with continue-on-error handlers for large imports
- Consider denormalized summary fields in OLTP for read-heavy analytics, balanced against maintenance overhead

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common transaction-related issues and resolutions:
- Deadlocks: Ensure consistent lock ordering across procedures; reduce transaction duration; configure lock wait timeout
- Lost updates: Implement optimistic locking with version columns; compare-and-swap updates
- Long-running transactions: Break large operations into smaller chunks; use batch imports with error tracking
- Isolation anomalies: Choose appropriate isolation levels; READ COMMITTED for most OLTP; SERIALIZABLE for strict consistency
- Monitoring and diagnostics: Use provided queries to inspect lock waits and current locks; review transaction logs
- Validation failures: Use savepoints for partial rollbacks; signal custom errors with meaningful messages

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L263)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L190-L215)

## Conclusion
The Road Accident Analysis System employs robust transaction management through stored procedures that enforce ACID properties, embed business validations, and provide mechanisms for error handling and partial rollbacks. Concurrency control strategies, including pessimistic and optimistic locking, along with isolation level configurations, ensure data consistency under high concurrency. The star schema and ETL procedures support efficient analytical reporting while maintaining operational transaction integrity. Adhering to best practices for transaction design, locking, and monitoring will sustain system reliability and performance.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Practical Examples and Usage References
- Register a new accident: see stored procedure definition and sample call
- Add a vehicle: see stored procedure definition and sample call
- Add a person: see stored procedure definition and sample call
- Delete an accident: see stored procedure definition and sample call
- Update severity with validation: see stored procedure definition and validation logic
- Batch import vehicles: see stored procedure definition and error handling behavior

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L267-L279)

### Data Integrity and Normalization
- The schema is verified to be in Third Normal Form with documented intentional denormalizations for performance
- Recommendations include lookup tables for controlled vocabularies and potential normalization of geographic hierarchies

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)

### Sample Dataset
- Representative sample data for locations, weather, accidents, vehicles, and persons
- Verification queries included to confirm referential integrity and counts

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)