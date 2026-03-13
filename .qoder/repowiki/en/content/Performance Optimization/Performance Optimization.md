# Performance Optimization

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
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
This document provides comprehensive performance optimization strategies for the Road Accident Analysis System. It covers indexing strategies for both OLTP and OLAP workloads, aggregate table design for analytical queries, concurrency control and locking strategies, and operational monitoring. Practical examples and measurement methodologies are included to guide tuning for transactional and analytical workloads.

## Project Structure
The repository organizes performance-relevant assets across:
- OLTP schema creation and index definitions
- Data warehouse star schema with dimension tables, fact tables, bridge tables, and aggregate tables
- Concurrency control and locking strategies
- Transaction examples demonstrating atomicity and error handling
- Sample data and ER diagram for schema visualization

```mermaid
graph TB
subgraph "OLTP Layer"
OLTP_DB["DBMS (OLTP)"]
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "DW Layer"
DW_DB["DBMS_DW (Data Warehouse)"]
DIM_DATE["DimDate"]
DIM_TIME["DimTime"]
DIM_LOC["DimLocation"]
DIM_WEATHER["DimWeather"]
DIM_VEH["DimVehicle"]
DIM_PERSON["DimPerson"]
DIM_TYPE["DimAccidentType"]
FACT["FactAccident"]
BR_VEH["BridgeAccidentVehicle"]
BR_PER["BridgeAccidentPerson"]
AGG_M["AggAccidentMonthly"]
AGG_D["AggAccidentDaily"]
end
OLTP_DB --> DW_DB
ACC --> FACT
LOC --> DIM_LOC
WEA --> DIM_WEATHER
VEH --> DIM_VEH
PER --> DIM_PERSON
FACT --> DIM_DATE
FACT --> DIM_TIME
FACT --> DIM_TYPE
FACT --> BR_VEH
FACT --> BR_PER
FACT --> AGG_M
FACT --> AGG_D
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L175)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
- OLTP tables with primary keys, foreign keys, and indexes optimized for transactional queries
- Data warehouse star schema with dimensional tables and a fact table
- Aggregate tables for monthly and daily summaries
- Stored procedures for ETL and analytics
- Concurrency control mechanisms including pessimistic and optimistic locking, isolation levels, and deadlock prevention

Key performance-relevant elements:
- Spatial indexing on geographic coordinates
- Composite indexes on frequently filtered columns
- Unique indexes to reduce gap locking
- Optimized ETL procedures and aggregate refresh strategies

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L175)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)

## Architecture Overview
The system separates transactional (OLTP) and analytical (DW) concerns:
- OLTP stores raw event data with indexes for fast inserts and updates
- DW transforms and aggregates data for reporting and analytics
- ETL procedures move data from OLTP to DW and populate dimension tables
- Aggregate tables accelerate common analytical queries

```mermaid
sequenceDiagram
participant APP as "Application"
participant OLTP as "DBMS (OLTP)"
participant PROC as "LoadFactAccidents()"
participant DW as "DBMS_DW (DW)"
participant DIM as "Dimension Tables"
APP->>OLTP : Insert/update Accident/Vehicle/Person
APP->>PROC : Invoke ETL procedure
PROC->>OLTP : Read recent Accident records
PROC->>DIM : Join with DimLocation/DimWeather/DimAccidentType
PROC->>DW : Insert into FactAccident
PROC->>DW : Insert into AggAccidentMonthly/Daily
PROC-->>APP : Completion status
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

## Detailed Component Analysis

### OLTP Indexing and Spatial Strategies
- Location: composite index on latitude and longitude for spatial queries; indexes on city and state for filtering
- Weather: index on observed_at for time-series queries; composite index on latitude and longitude for proximity searches
- Accident: indexes on occurred_at, severity, location_id, and weather_id for transactional filtering
- Vehicle and Person: indexes on accident_id and type/role for joins and filtering
- Unique index on report_no to prevent gaps and improve concurrency

These indexes support:
- Fast joins between OLTP and DW
- Efficient time-range scans
- Spatial proximity and geographic filtering
- Reduced lock contention through unique constraints

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L215-L221)

### Data Warehouse Indexing and Covering Indexes
- FactAccident: indexes on foreign keys to speed up joins with dimensional tables
- Dimension tables: primary keys serve as clustered indexes; consider composite indexes on frequently filtered attributes (e.g., DimLocation by state/city)
- Covering indexes: include frequently selected columns to avoid key lookups in analytical queries

Benefits:
- Accelerate analytical GROUP BY and JOIN operations
- Reduce I/O for common report queries

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L211-L216)

### Aggregate Tables and Materialized Summaries
- AggAccidentMonthly: pre-aggregates by year_month, location_key, and accident_type_key for trend analysis
- AggAccidentDaily: pre-aggregates by date_key and location_key for hotspot and time-based analysis
- Refresh strategy: scheduled ETL to update aggregates after fact table loads

Advantages:
- Eliminate expensive GROUP BY operations
- Improve response times for dashboards and reports

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L206)

### Concurrency Control and Locking Strategies
- Pessimistic locking: SELECT ... FOR UPDATE and SELECT ... FOR SHARE for consistent reads and exclusive updates
- Optimistic locking: version column with stored procedure to detect conflicts and signal retries
- Table-level locks: READ/WRITE locks for bulk operations
- Deadlock prevention: consistent lock ordering across tables
- Isolation levels: demonstrations of READ UNCOMMITTED, READ COMMITTED, REPEATABLE READ, and SERIALIZABLE
- Gap locking prevention: unique indexes to reduce gap locks during concurrent inserts

Operational guidance:
- Keep transactions short and ordered consistently
- Use appropriate isolation levels for workload characteristics
- Monitor lock waits and deadlocks
- Apply optimistic locking for low-conflict scenarios

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L11-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L175)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Transaction Examples and Atomicity
- RegisterAccident: inserts into Location, Weather, and Accident atomically
- AddVehicleToAccident: inserts vehicle and updates accident counts atomically
- AddPersonToAccident: inserts person and updates injury/fatality counts atomically
- DeleteAccident: cascade deletes with controlled rollback
- UpdateAccidentSeverity: uses savepoints for partial rollback validation
- BatchImportVehicles: demonstrates error handling and transaction boundaries

Best practices:
- Encapsulate related DML within a single transaction
- Validate business rules before committing
- Use savepoints for conditional rollback points
- Handle exceptions and roll back on errors

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L175)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

### ETL and Dimension Population
- PopulateDimDate: generates date dimension entries for a date range
- PopulateDimTime: generates time dimension entries for all minutes in a day
- LoadFactAccidents: extracts recent OLTP records, joins with dimensional tables, and inserts into the fact table

Guidelines:
- Partition or limit extraction windows to reduce load
- Use staging buffers for large batches
- Validate referential integrity before inserts
- Schedule ETL during off-peak hours

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L286)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

### Query Patterns and Optimization Techniques
Common analytical queries include:
- Trend analysis by month using DimDate
- Weather impact analysis using DimWeather
- Hotspot analysis by location using DimLocation
- Time-of-day analysis using DimTime

Optimization techniques:
- Ensure indexes on join keys and filter predicates
- Use covering indexes to avoid key lookups
- Prefer INNER JOINs where appropriate and use LEFT JOINs sparingly
- Limit SELECT lists to required columns
- Use LIMIT for exploratory queries

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L372)

## Dependency Analysis
The system’s performance depends on the relationships among OLTP and DW components.

```mermaid
erDiagram
LOCATION ||--o{ ACCIDENT : "occurs_at"
WEATHER ||--o{ ACCIDENT : "conditions_during"
ACCIDENT ||--o{ VEHICLE : "involves"
ACCIDENT ||--o{ PERSON : "involves"
ACCIDENT }o--|| FACT : "populates"
LOCATION }o--|| DIM_LOC : "maps to"
WEATHER }o--|| DIM_WEATHER : "maps to"
ACCIDENT_TYPE }o--|| DIM_TYPE : "maps to"
VEHICLE }o--|| DIM_VEH : "maps to"
PERSON }o--|| DIM_PERSON : "maps to"
```

**Diagram sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L114-L150)

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L114-L150)

## Performance Considerations

### Indexing Strategies
- OLTP composite indexes:
  - Location(latitude, longitude), Location(city), Location(state)
  - Weather(observed_at), Weather(latitude, longitude)
  - Accident(occurred_at), Accident(severity), Accident(location_id), Accident(weather_id)
  - Vehicle(accident_id), Vehicle(type)
  - Person(accident_id), Person(role)
- DW indexes:
  - FactAccident(date_key), FactAccident(location_key), FactAccident(weather_key), FactAccident(accident_type_key)
- Spatial indexing:
  - Geographic coordinates indexed for proximity and bounding-box queries
- Unique indexes:
  - report_no to reduce gap locks and improve concurrency

### Aggregate Tables and Pre-Aggregation
- AggAccidentMonthly: accelerates monthly trend analysis
- AggAccidentDaily: accelerates daily hotspots and time-of-day analysis
- Refresh cadence: align with ETL window and reporting SLAs

### Concurrency and Locking Tuning
- Isolation levels:
  - READ COMMITTED for OLTP to minimize lock duration
  - REPEATABLE READ for analytical reads requiring consistency
- Lock wait timeout:
  - Configure session-level lock wait timeout to fail fast on contention
- Deadlock prevention:
  - Enforce consistent lock ordering across tables
- Optimistic vs pessimistic:
  - Use optimistic locking for low-conflict write scenarios
  - Use pessimistic locking for high-contention updates

### ETL and Batch Operations
- Limit extraction windows to recent data
- Use staging and batch sizes tuned to system capacity
- Validate and deduplicate before inserts
- Schedule ETL during off-peak hours

### Monitoring and Measurement
- Track lock waits and deadlocks
- Monitor transaction durations and throughput
- Measure query latency for top analytical queries
- Track ETL job runtime and row counts

[No sources needed since this section provides general guidance]

## Troubleshooting Guide

### Common Performance Issues and Remedies
- Slow analytical queries:
  - Verify indexes on join keys and filter columns
  - Confirm aggregate tables are populated and current
  - Review query plans for missing indexes or unnecessary sorts
- High lock contention:
  - Reduce transaction duration and scope
  - Apply consistent lock ordering
  - Consider optimistic locking for write-heavy scenarios
- Deadlocks:
  - Inspect lock wait and lock status queries
  - Adjust isolation level and lock timeout
  - Retry application logic for optimistic updates
- Long-running ETL:
  - Narrow extraction windows
  - Increase batch sizes gradually
  - Monitor resource utilization during ETL

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)

### Operational Checks
- Verify indexes exist and are used by queries
- Confirm aggregate tables are refreshed regularly
- Ensure unique constraints are in place to reduce gap locks
- Validate ETL procedures complete successfully and within SLAs

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L211-L216)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L215-L221)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

## Conclusion
The Road Accident Analysis System employs a balanced design combining OLTP and DW components with targeted indexing, aggregate tables, and robust concurrency controls. By applying the strategies outlined—composite and covering indexes, spatial indexing, aggregate precomputation, and careful transaction and isolation management—the system can achieve strong performance for both transactional and analytical workloads. Regular monitoring and iterative tuning will ensure sustained performance as data volumes grow.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Practical Tuning Scenarios and Methodologies
- Scenario 1: Trend reporting performance
  - Measure baseline query latency for monthly trend queries
  - Add or verify indexes on DimDate and FactAccident
  - Confirm AggAccidentMonthly is refreshed and used
  - Retest latency and compare improvement
- Scenario 2: Real-time incident updates under load
  - Profile transaction durations for RegisterAccident and AddVehicleToAccident
  - Ensure unique report_no prevents gap locks
  - Test with higher concurrency and adjust isolation level if needed
  - Monitor lock waits and adjust lock timeout
- Scenario 3: ETL throughput
  - Benchmark ETL runtime for LoadFactAccidents
  - Narrow extraction window and increase batch size incrementally
  - Validate completion and row counts
  - Schedule ETL during off-peak hours

[No sources needed since this section provides general guidance]