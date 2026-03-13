# Stored Procedures

<cite>
**Referenced Files in This Document**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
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
This document provides comprehensive documentation for the stored procedures in the Road Accident Analysis System. It focuses on five core procedures: RegisterAccident, AddVehicleToAccident, AddPersonToAccident, DeleteAccident, UpdateAccidentSeverity, and BatchImportVehicles. For each procedure, we explain purpose, parameters, implementation details, parameter validation, data insertion logic, business rule enforcement, transaction flow, error handling, and rollback strategies. We also include practical usage examples, optimization tips, and best practices for maintaining data integrity.

## Project Structure
The stored procedures are defined in the transaction examples script and complemented by the database schema, sample data, and concurrency control strategies. The schema defines the core tables and foreign keys used by the procedures.

```mermaid
graph TB
subgraph "Transaction Scripts"
TE["transaction_examples.sql"]
LS["locking_strategies.sql"]
end
subgraph "Schema"
SCHEMA["01_create_database.sql"]
end
subgraph "Sample Data"
SD["sample_data.sql"]
end
subgraph "Data Warehouse"
DW["star_schema_design.sql"]
end
TE --> SCHEMA
LS --> SCHEMA
SD --> SCHEMA
DW --> SCHEMA
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)

## Core Components
This section documents each stored procedure with its purpose, parameters, implementation details, and business rules.

- RegisterAccident
  - Purpose: Create a new accident record by inserting associated Location and Weather records, then linking them to a new Accident record.
  - Parameters:
    - p_report_no: Unique identifier for the accident report.
    - p_occurred_at: Timestamp of the incident.
    - p_latitude, p_longitude: Geographic coordinates.
    - p_road_name, p_city: Address/location details.
    - p_severity, p_collision_type: Accident classification attributes.
    - p_weather_desc, p_temp_c: Weather conditions at the time.
  - Implementation highlights:
    - Inserts into Location, Weather, and Accident in sequence.
    - Uses transaction with automatic rollback on exceptions.
    - Returns the newly created accident_id.
  - Business rules:
    - Report number must be unique (schema enforces uniqueness).
    - Weather and location records are inserted with provided coordinates and timestamps.
  - Transaction flow:
    - Start transaction -> Insert Location -> Insert Weather -> Insert Accident -> Commit.
    - On error, rollback and rethrow.
  - Error handling:
    - EXIT HANDLER triggers rollback and rethrow on SQL exceptions.
  - Practical usage example:
    - CALL RegisterAccident('RPT-2024-001', '2024-01-15 14:30:00', 40.7128, -74.0060, 'Main St', 'New York', 'Serious', 'Rear-end', 'Clear', 22.5);

- AddVehicleToAccident
  - Purpose: Add a vehicle record to an existing accident and increment the vehicle count.
  - Parameters:
    - p_accident_id: Target accident identifier.
    - p_vehicle_type, p_vehicle_make, p_vehicle_model, p_vehicle_year: Vehicle details.
  - Implementation highlights:
    - Inserts into Vehicle with provided details.
    - Updates Accident.num_vehicles by 1.
    - Atomic operation with transaction and rollback on errors.
  - Business rules:
    - The referenced accident must exist (foreign key constraint).
    - Vehicle count is incremented unconditionally upon successful insert.
  - Transaction flow:
    - Start transaction -> Insert Vehicle -> Update Accident.num_vehicles -> Commit.
    - On error, rollback and rethrow.
  - Error handling:
    - EXIT HANDLER triggers rollback and rethrow on SQL exceptions.
  - Practical usage example:
    - CALL AddVehicleToAccident(1, 'Sedan', 'Honda', 'Accord', 2021);

- AddPersonToAccident
  - Purpose: Add a person record to an existing accident and update injury-related counts based on injury severity.
  - Parameters:
    - p_accident_id: Target accident identifier.
    - p_role, p_age, p_sex, p_injury_severity: Person details and injury classification.
  - Implementation highlights:
    - Inserts into Person with provided details.
    - Updates Accident counts depending on injury severity:
      - Fatal: increments both num_fatalities and num_injured.
      - Serious/Minor: increments num_injured.
      - None: no count change.
    - Atomic operation with transaction and rollback on errors.
  - Business rules:
    - The referenced accident must exist (foreign key constraint).
    - Injury severity determines which counters are updated.
  - Transaction flow:
    - Start transaction -> Insert Person -> Conditional update of counts -> Commit.
    - On error, rollback and rethrow.
  - Error handling:
    - EXIT HANDLER triggers rollback and rethrow on SQL exceptions.
  - Practical usage example:
    - CALL AddPersonToAccident(1, 'Driver', 35, 'Male', 'Serious');

- DeleteAccident
  - Purpose: Remove an accident and cascade delete related Person and Vehicle records.
  - Parameters:
    - p_accident_id: Identifier of the accident to delete.
  - Implementation highlights:
    - Deletes Person entries (via cascade).
    - Deletes Vehicle entries (via cascade).
    - Deletes the Accident record.
    - Atomic operation with transaction and rollback on errors.
  - Business rules:
    - Deletion cascades from Accident to Person and Vehicle due to foreign key constraints.
  - Transaction flow:
    - Start transaction -> Delete Person -> Delete Vehicle -> Delete Accident -> Commit.
    - On error, rollback and rethrow.
  - Error handling:
    - EXIT HANDLER triggers rollback and rethrow on SQL exceptions.
  - Practical usage example:
    - CALL DeleteAccident(1);

- UpdateAccidentSeverity
  - Purpose: Update the severity of an accident with validation that Fatal accidents must have at least one fatality.
  - Parameters:
    - p_accident_id: Target accident identifier.
    - p_new_severity: New severity value.
  - Implementation highlights:
    - Starts transaction and sets a savepoint before the update.
    - Updates Accident.severity.
    - Validates severity change:
      - If new severity is Fatal, checks that num_fatalities > 0.
      - If invalid, rolls back to savepoint and raises an error.
    - Commits on success.
  - Business rules:
    - Fatal severity requires at least one fatality.
  - Transaction flow:
    - Start transaction -> Savepoint -> Update severity -> Validate -> Commit or rollback to savepoint.
    - On error, rollback and rethrow.
  - Error handling:
    - EXIT HANDLER triggers rollback and rethrow on SQL exceptions.
    - Additional validation uses rollback to savepoint and signal error.
  - Practical usage example:
    - CALL UpdateAccidentSeverity(1, 'Fatal'); // Requires num_fatalities > 0.

- BatchImportVehicles
  - Purpose: Demonstrate batch insertion of vehicles for an accident with error handling and partial rollback behavior.
  - Parameters:
    - p_accident_id: Target accident identifier.
  - Implementation highlights:
    - Declares a continue handler for SQLEXCEPTION to increment an error counter and rollback on error.
    - Performs a multi-row INSERT into Vehicle for the given accident.
    - Checks error count and either commits or rolls back, returning a status message.
  - Business rules:
    - The referenced accident must exist (foreign key constraint).
    - Batch insert is attempted atomically; failures trigger rollback.
  - Transaction flow:
    - Start transaction -> Attempt batch insert -> Check error count -> Commit or rollback -> Return status.
    - On exception, rollback and increment error count.
  - Error handling:
    - CONTINUE HANDLER increments error_count and performs rollback.
    - Final decision depends on error_count.
  - Practical usage example:
    - CALL BatchImportVehicles(1); // Inserts sample vehicles for accident 1.

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L98)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L108-L141)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L152-L174)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L226-L261)

## Architecture Overview
The stored procedures operate against the core OLTP schema and enforce referential integrity through foreign keys. They encapsulate business logic and transaction boundaries to ensure atomicity and consistency.

```mermaid
graph TB
ACC["Accident"]
LOC["Location"]
WEATHER["Weather"]
VEHICLE["Vehicle"]
PERSON["Person"]
ACC --- LOC
ACC --- WEATHER
ACC --- VEHICLE
ACC --- PERSON
subgraph "Procedures"
RA["RegisterAccident"]
AV["AddVehicleToAccident"]
AP["AddPersonToAccident"]
DA["DeleteAccident"]
US["UpdateAccidentSeverity"]
BI["BatchImportVehicles"]
end
RA --> LOC
RA --> WEATHER
RA --> ACC
AV --> VEHICLE
AV --> ACC
AP --> PERSON
AP --> ACC
DA --> PERSON
DA --> VEHICLE
DA --> ACC
US --> ACC
BI --> VEHICLE
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L48-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L261)

## Detailed Component Analysis

### RegisterAccident
- Purpose: Create a new accident with associated location and weather records.
- Parameters: See Core Components.
- Validation and business rules:
  - Report number uniqueness enforced by schema.
  - Coordinates and timestamps used consistently across Location and Weather.
- Transaction flow:
  - Insert Location -> Insert Weather -> Insert Accident -> Commit.
  - On error: rollback and rethrow.
- Error handling:
  - EXIT HANDLER manages rollback and propagation.
- Practical example:
  - CALL RegisterAccident('RPT-2024-001', '2024-01-15 14:30:00', 40.7128, -74.0060, 'Main St', 'New York', 'Serious', 'Rear-end', 'Clear', 22.5);

```mermaid
sequenceDiagram
participant Caller as "Caller"
participant Proc as "RegisterAccident"
participant Loc as "Location"
participant Wx as "Weather"
participant Acc as "Accident"
Caller->>Proc : "Call with parameters"
Proc->>Proc : "START TRANSACTION"
Proc->>Loc : "INSERT (coordinates, address)"
Loc-->>Proc : "location_id"
Proc->>Wx : "INSERT (observed_at, coordinates, weather)"
Wx-->>Proc : "weather_id"
Proc->>Acc : "INSERT (report_no, occurred_at, location_id, severity, collision_type, weather_id)"
Acc-->>Proc : "accident_id"
Proc->>Proc : "COMMIT"
Proc-->>Caller : "new_accident_id"
Note over Proc : "On error : ROLLBACK and RESIGNAL"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)

### AddVehicleToAccident
- Purpose: Add a vehicle to an accident and update the vehicle count.
- Parameters: See Core Components.
- Validation and business rules:
  - Foreign key ensures the accident exists.
  - Vehicle count is incremented unconditionally after successful insert.
- Transaction flow:
  - Insert Vehicle -> Update Accident.num_vehicles -> Commit.
  - On error: rollback and rethrow.
- Error handling:
  - EXIT HANDLER manages rollback and propagation.

```mermaid
sequenceDiagram
participant Caller as "Caller"
participant Proc as "AddVehicleToAccident"
participant Veh as "Vehicle"
participant Acc as "Accident"
Caller->>Proc : "Call with parameters"
Proc->>Proc : "START TRANSACTION"
Proc->>Veh : "INSERT (accident_id, type, make, model, year)"
Proc->>Acc : "UPDATE num_vehicles = num_vehicles + 1"
Proc->>Proc : "COMMIT"
Note over Proc : "On error : ROLLBACK and RESIGNAL"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L98)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L98)

### AddPersonToAccident
- Purpose: Add a person to an accident and update injury-related counts based on severity.
- Parameters: See Core Components.
- Validation and business rules:
  - Foreign key ensures the accident exists.
  - Updates depend on injury severity:
    - Fatal: increments both num_fatalities and num_injured.
    - Serious/Minor: increments num_injured.
    - None: no change.
- Transaction flow:
  - Insert Person -> Conditional update -> Commit.
  - On error: rollback and rethrow.
- Error handling:
  - EXIT HANDLER manages rollback and propagation.

```mermaid
flowchart TD
Start(["Function Entry"]) --> InsertPerson["Insert Person record"]
InsertPerson --> CheckSeverity{"Injury severity?"}
CheckSeverity --> |Fatal| UpdateFatal["Update num_fatalities and num_injured"]
CheckSeverity --> |Serious/Minor| UpdateInjured["Update num_injured"]
CheckSeverity --> |None| NoChange["No count change"]
UpdateFatal --> Commit["Commit"]
UpdateInjured --> Commit
NoChange --> Commit
Commit --> End(["Function Exit"])
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L108-L141)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L108-L141)

### DeleteAccident
- Purpose: Remove an accident and cascade-delete related Person and Vehicle records.
- Parameters: See Core Components.
- Validation and business rules:
  - Cascading deletes via foreign keys remove Person and Vehicle records.
- Transaction flow:
  - Delete Person -> Delete Vehicle -> Delete Accident -> Commit.
  - On error: rollback and rethrow.
- Error handling:
  - EXIT HANDLER manages rollback and propagation.

```mermaid
sequenceDiagram
participant Caller as "Caller"
participant Proc as "DeleteAccident"
participant Per as "Person"
participant Veh as "Vehicle"
participant Acc as "Accident"
Caller->>Proc : "Call with accident_id"
Proc->>Proc : "START TRANSACTION"
Proc->>Per : "DELETE WHERE accident_id = p_accident_id"
Proc->>Veh : "DELETE WHERE accident_id = p_accident_id"
Proc->>Acc : "DELETE WHERE accident_id = p_accident_id"
Proc->>Proc : "COMMIT"
Note over Proc : "On error : ROLLBACK and RESIGNAL"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L152-L174)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L152-L174)

### UpdateAccidentSeverity
- Purpose: Update severity with validation that Fatal severity requires at least one fatality.
- Parameters: See Core Components.
- Validation and business rules:
  - Sets a savepoint before update.
  - If new severity is Fatal, checks num_fatalities > 0.
  - If invalid, rolls back to savepoint and signals an error.
- Transaction flow:
  - Start transaction -> Savepoint -> Update severity -> Validate -> Commit or rollback to savepoint.
  - On error: rollback and rethrow.
- Error handling:
  - EXIT HANDLER manages rollback and propagation.
  - Additional validation uses rollback to savepoint and signal error.

```mermaid
flowchart TD
Start(["Function Entry"]) --> BeginTx["START TRANSACTION"]
BeginTx --> Savepoint["SAVEPOINT before_update"]
Savepoint --> UpdateSeverity["UPDATE severity"]
UpdateSeverity --> CheckSeverity{"New severity = 'Fatal'?"}
CheckSeverity --> |Yes| CheckFatal{"num_fatalities > 0?"}
CheckSeverity --> |No| Commit["COMMIT"]
CheckFatal --> |No| RollbackSP["ROLLBACK TO SAVEPOINT before_update"]
RollbackSP --> SignalErr["SIGNAL SQLSTATE '45000'"]
CheckFatal --> |Yes| Commit
Commit --> End(["Function Exit"])
SignalErr --> End
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

### BatchImportVehicles
- Purpose: Demonstrate batch insertion with error handling and partial rollback behavior.
- Parameters: See Core Components.
- Validation and business rules:
  - Foreign key ensures the accident exists.
  - Multi-row insert attempts are handled with continue on error.
- Transaction flow:
  - Start transaction -> Attempt batch insert -> Check error count -> Commit or rollback -> Return status.
  - On exception: rollback and increment error count.
- Error handling:
  - CONTINUE HANDLER increments error_count and performs rollback.
  - Final decision depends on error_count.

```mermaid
sequenceDiagram
participant Caller as "Caller"
participant Proc as "BatchImportVehicles"
participant Veh as "Vehicle"
Caller->>Proc : "Call with accident_id"
Proc->>Proc : "START TRANSACTION"
Proc->>Proc : "DECLARE CONTINUE HANDLER"
Proc->>Veh : "INSERT INTO Vehicle (accident_id, type, make, model, year)"
Proc->>Proc : "IF error_count > 0 THEN ROLLBACK"
Proc->>Proc : "ELSE COMMIT"
Proc-->>Caller : "Status message"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L226-L261)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L226-L261)

## Dependency Analysis
The procedures depend on the schema’s tables and foreign keys. The following diagram shows the dependencies and relationships.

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
varchar collision_type
int weather_id FK
int num_vehicles
int num_injured
int num_fatalities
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
LOCATION ||--o{ ACCIDENT : "location_id"
WEATHER ||--o{ ACCIDENT : "weather_id"
ACCIDENT ||--o{ VEHICLE : "accident_id"
ACCIDENT ||--o{ PERSON : "accident_id"
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

## Performance Considerations
- Transaction scope: Keep procedures short to minimize lock duration and improve concurrency.
- Index usage: Leverage existing indexes on Accident (occurred_at, severity, location_id, weather_id) and Vehicle/Person (accident_id) to speed up joins and updates.
- Batch operations: Use multi-row inserts where applicable (as shown in BatchImportVehicles) to reduce round trips.
- Isolation levels: Choose appropriate isolation levels for reporting vs. transactional workloads to balance consistency and throughput.
- Locking strategies: Prefer row-level locks and consistent ordering to avoid deadlocks (see locking strategies).
- Monitoring: Use information_schema views to monitor lock waits and optimize contention.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Common errors and resolutions:
  - Constraint violations (e.g., non-existent accident_id): Ensure the target accident exists before calling AddVehicleToAccident, AddPersonToAccident, or DeleteAccident.
  - Fatal severity validation failure: UpdateAccidentSeverity will fail if severity is set to Fatal without at least one fatality; adjust counts accordingly.
  - Batch import failures: BatchImportVehicles uses a continue handler; inspect error_count and review input parameters.
  - Deadlocks and timeouts: Tune innodb_lock_wait_timeout and ensure consistent lock ordering across procedures.
- Monitoring:
  - Use provided queries to check lock waits and lock status for diagnosing contention issues.

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L226-L261)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The stored procedures encapsulate critical business operations for the Road Accident Analysis System, enforcing referential integrity, atomicity, and business rules. By leveraging transactions, savepoints, and robust error handling, they ensure data consistency and reliability. Following the best practices outlined here will help maintain performance and scalability under concurrent workloads.