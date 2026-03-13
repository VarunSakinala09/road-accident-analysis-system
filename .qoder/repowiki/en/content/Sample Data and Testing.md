# Sample Data and Testing

<cite>
**Referenced Files in This Document**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
This document provides comprehensive guidance for sample data implementation and testing strategies in the Road Accident Analysis System. It documents the structure and content of the sample dataset used for demonstration and testing, outlines verification queries and test scenarios across major components, and explains methodologies for validating data integrity, transaction processing, and analytical query performance. Practical examples cover test data generation, validation procedures, regression testing, edge-case testing for boundary conditions and error scenarios, concurrent access situations, automated testing strategies, continuous integration considerations, and quality assurance processes. Guidance is also provided for creating custom test datasets and validating system behavior under various load conditions.

## Project Structure
The repository organizes the system around:
- OLTP schema creation and constraints
- Sample data insertion script
- Data warehouse star schema design and ETL procedures
- Transaction examples and stored procedures
- Concurrency control and locking strategies
- Normalization analysis and ER diagram

```mermaid
graph TB
subgraph "OLTP Schema"
SCHEMA["01_create_database.sql"]
SAMPLE["sample_data.sql"]
TXNS["transaction_examples.sql"]
CONCUR["locking_strategies.sql"]
NORM["normalization_analysis.md"]
ER["er_diagram.mmd"]
end
subgraph "Data Warehouse"
DW["star_schema_design.sql"]
end
SCHEMA --> SAMPLE
SCHEMA --> TXNS
SCHEMA --> CONCUR
SCHEMA --> NORM
ER --> SCHEMA
SCHEMA --> DW
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Core Components
- OLTP Entities: Location, Weather, Accident, Vehicle, Person
- Data Warehouse: Star schema with dimensional tables, fact table, bridge tables, and aggregates
- Transactions: Stored procedures for registering accidents, adding vehicles/persons, deleting accidents, updating severity, and batch imports
- Concurrency Control: Pessimistic locking (SELECT ... FOR UPDATE/SHARE), optimistic locking with versioning, table-level locks, deadlock prevention, isolation levels, and monitoring
- Normalization: Verified 3NF compliance with documented intentional denormalizations for performance

Key implementation references:
- OLTP schema and constraints: [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L10-L127)
- Sample data insertion: [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)
- DW star schema and ETL: [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L321)
- Transaction procedures: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L14-L261)
- Concurrency strategies: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L246)
- Normalization analysis: [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L12-L176)
- ER diagram: [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L10-L127)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L11-L321)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L14-L261)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L246)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L12-L176)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Architecture Overview
The system follows an OLTP-to-DW ETL architecture:
- OLTP stores operational data with referential integrity and indexes
- DW transforms and aggregates data for analytics with dimensional modeling
- ETL procedures populate the fact table and bridge tables
- Transactions encapsulate business logic and maintain ACID properties
- Concurrency control mechanisms ensure consistency under concurrent access

```mermaid
graph TB
OLTP["OLTP Schema<br/>Location, Weather, Accident, Vehicle, Person"]
ETL["ETL Procedures<br/>PopulateDimDate, PopulateDimTime, LoadFactAccidents"]
DW["DW Star Schema<br/>DimDate, DimTime, DimLocation, DimWeather, DimVehicle, DimPerson, DimAccidentType, FactAccident, Bridge tables, Aggregates"]
OLTP --> ETL
ETL --> DW
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L10-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L221-L321)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L14-L261)

## Detailed Component Analysis

### Sample Dataset Structure and Content
The sample dataset populates:
- Location: representative US locations with coordinates and administrative fields
- Weather: observations with temperature, precipitation, visibility, wind speed, and description
- Accident: incident records with severity, collision type, road/light conditions, weather linkage, alcohol flag, and counts
- Vehicle: vehicles involved in accidents with type, make, model, year
- Person: individuals involved with role, age, sex, and injury severity

Verification queries include:
- Count checks per table
- Join verification to confirm relationships

Practical references:
- Sample data insertions: [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)
- Verification queries: [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L81-L110)

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L81-L110)

### OLTP Schema and Integrity
- Tables define primary keys, foreign keys, and indexes for performance and integrity
- Referential integrity constraints link Accident to Location and Weather, and Vehicle/Person to Accident
- Indexes support frequent queries by time, severity, location, and weather

References:
- Schema definition: [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

### Data Warehouse Star Schema and ETL
- Dimension tables: Date, Time, Location, Weather, Vehicle, Person, Accident Type
- Fact table: Accident facts with foreign keys to dimensions and measures
- Bridge tables: Accident-Vehicle and Accident-Person for many-to-many relationships
- Aggregates: Monthly and daily summaries for performance
- ETL procedures: Populate dimension tables and load fact table from OLTP

References:
- DW design: [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L321)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L321)

### Transaction Processing
Transactions encapsulate business operations with atomicity and error handling:
- RegisterAccident: inserts Location, Weather, and Accident in a single transaction
- AddVehicleToAccident: inserts Vehicle and updates Accident vehicle count
- AddPersonToAccident: inserts Person and updates Injury/Fatality counts
- DeleteAccident: cascade deletion of related records
- UpdateAccidentSeverity: uses savepoint for partial rollback validation
- BatchImportVehicles: demonstrates error handling and batch operations

References:
- Transaction procedures: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L261)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L261)

### Concurrency Control and Locking Strategies
- Pessimistic locking: SELECT ... FOR UPDATE/SHARE to coordinate modifications
- Optimistic locking: version column with stored procedure to detect conflicts
- Table-level locks: READ/WRITE for bulk operations
- Deadlock prevention: consistent lock ordering and timeout configuration
- Isolation levels: demonstrations for READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ, SERIALIZABLE
- Monitoring: queries to inspect lock waits and lock status

References:
- Concurrency strategies: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L246)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L246)

### Normalization and Data Integrity
- 1NF, 2NF, and 3NF compliance verified with no repeating groups and no partial/transitive dependencies
- Intentional denormalizations documented for performance (summary counts)
- Recommendations for lookup tables and normalization improvements

References:
- Normalization analysis: [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L12-L176)

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L12-L176)

### ER Diagram and Relationships
- Entities and relationships: Location–Accident, Weather–Accident, Accident–Vehicle, Accident–Person
- Keys and attributes defined for each entity

References:
- ER diagram: [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Dependency Analysis
The following diagram maps dependencies among core components:

```mermaid
graph TB
ACC["Accident"]
LOC["Location"]
WTHR["Weather"]
VEH["Vehicle"]
PER["Person"]
DDATE["DimDate"]
DTIME["DimTime"]
DLOC["DimLocation"]
DWEA["DimWeather"]
DVEH["DimVehicle"]
DPER["DimPerson"]
DAT["DimAccidentType"]
FACT["FactAccident"]
BR1["BridgeAccidentVehicle"]
BR2["BridgeAccidentPerson"]
AGGM["AggAccidentMonthly"]
AGGD["AggAccidentDaily"]
ACC --> LOC
ACC --> WTHR
ACC --> VEH
ACC --> PER
FACT --> DDATE
FACT --> DTIME
FACT --> DLOC
FACT --> DWEA
FACT --> DAT
FACT --> BR1
FACT --> BR2
FACT --> AGGM
FACT --> AGGD
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L206)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L206)

## Performance Considerations
- Indexes on frequently queried columns (time, severity, location, weather) improve OLTP query performance
- DW indexes on date_key, location_key, weather_key, and accident_type_key optimize analytical queries
- ETL procedures leverage joins and derived metrics to populate the fact table efficiently
- Aggregation tables accelerate common reporting queries
- Concurrency strategies minimize lock contention and prevent deadlocks

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and remedies:
- Transaction failures: Use stored procedures with EXIT HANDLER and SAVEPOINT for controlled rollbacks
- Concurrency conflicts: Apply pessimistic or optimistic locking depending on workload characteristics
- Deadlocks: Enforce consistent lock ordering and set appropriate lock wait timeouts
- Monitoring: Use provided queries to inspect lock waits and lock status

References:
- Transaction error handling: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L32-L36)
- Optimistic locking: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L40-L67)
- Deadlock prevention: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)
- Lock monitoring: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L227-L246)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L32-L36)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L40-L67)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L227-L246)

## Conclusion
The Road Accident Analysis System integrates a robust OLTP schema with a star-schema data warehouse, comprehensive transaction procedures, and strong concurrency controls. The sample dataset provides realistic test coverage across all entities and relationships. Verification queries and transaction examples demonstrate end-to-end functionality. The provided strategies for data integrity, transaction processing, and analytical performance form the foundation for reliable testing, regression validation, and continuous integration.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### A. Verification Queries and Test Scenarios
- Count verification across Location, Weather, Accident, Vehicle, Person
- Relationship verification via joins between Accident, Location, Weather, Vehicle, Person
- Transaction scenarios: register accident, add vehicle/person, delete accident, update severity, batch import

References:
- Verification queries: [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L81-L110)
- Transaction scenarios: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L264-L279)

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L81-L110)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L264-L279)

### B. Edge Case Testing
- Boundary conditions: zero counts, null weather/location, extreme temperatures, invalid report numbers
- Error scenarios: constraint violations, missing foreign keys, invalid injury severity for fatal accidents
- Concurrent access: simulate simultaneous updates, verify deadlock prevention and optimistic/pessimistic locking behavior

References:
- Constraint validations: [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L205-L212)
- Locking strategies: [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L205-L212)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)

### C. Automated Testing and CI Considerations
- Unit tests: validate stored procedures and ETL procedures with known inputs and expected outputs
- Regression tests: rerun verification queries and transaction scenarios after schema or ETL changes
- Load tests: simulate concurrent access using multiple sessions and monitor lock waits and performance
- CI pipeline: include schema creation, sample data insertion, ETL execution, and verification steps

[No sources needed since this section provides general guidance]

### D. Creating Custom Test Datasets
- Extend sample_data.sql with additional rows for each entity
- Ensure referential integrity by inserting Location and Weather before Accident
- Use realistic ranges for numeric fields (counts, temperatures, damage)
- Validate with the provided verification queries

References:
- Sample data template: [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L110)

### E. Analytical Query Performance Validation
- Use DW star schema and ETL procedures to populate FactAccident
- Run aggregation queries against monthly and daily summary tables
- Compare performance with and without indexes; adjust indexes as needed

References:
- DW design and ETL: [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L321)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L321)