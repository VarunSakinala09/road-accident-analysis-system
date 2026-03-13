# Performance Monitoring and Metrics

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
This document provides comprehensive guidance for performance monitoring and metrics collection in the Road Accident Analysis System. It focuses on:
- OLTP transaction processing metrics: query execution times, lock wait times, and throughput
- OLAP analytical query metrics: aggregation performance and dimension scans
- ETL process metrics: dimension population and fact loading
- Aggregate table maintenance metrics: rollup refresh cadence and recalculation costs
- System health indicators: connection counts, buffer pool utilization, and replication lag
- Baseline establishment, regression detection, and capacity planning
- Alerting strategies and dashboard recommendations

The system comprises an operational OLTP schema and a data warehouse star schema with aggregate tables. Monitoring should track both transactional write paths and analytical read paths.

## Project Structure
The repository organizes performance-relevant assets by functional area:
- Operational OLTP schema and transactions
- Concurrency control and locking strategies
- Data warehouse star schema and aggregates
- Sample data and ER diagram for context

```mermaid
graph TB
subgraph "OLTP"
OLTP_DB["DBMS (Operational)"]
OLTP_Accident["Accident"]
OLTP_Location["Location"]
OLTP_Weather["Weather"]
OLTP_Vehicle["Vehicle"]
OLTP_Person["Person"]
end
subgraph "DW"
DW_DB["DBMS_DW (Data Warehouse)"]
DW_Fact["FactAccident"]
DW_DimDate["DimDate"]
DW_DimTime["DimTime"]
DW_DimLocation["DimLocation"]
DW_DimWeather["DimWeather"]
DW_DimVehicle["DimVehicle"]
DW_DimPerson["DimPerson"]
DW_DimAccidentType["DimAccidentType"]
DW_AggMonthly["AggAccidentMonthly"]
DW_AggDaily["AggAccidentDaily"]
end
OLTP_DB --> OLTP_Accident
OLTP_Accident --> OLTP_Location
OLTP_Accident --> OLTP_Weather
OLTP_Accident --> OLTP_Vehicle
OLTP_Accident --> OLTP_Person
DW_DB --> DW_Fact
DW_Fact --> DW_DimDate
DW_Fact --> DW_DimTime
DW_Fact --> DW_DimLocation
DW_Fact --> DW_DimWeather
DW_Fact --> DW_DimAccidentType
DW_Fact --> DW_DimVehicle
DW_Fact --> DW_DimPerson
DW_Fact --> DW_AggMonthly
DW_Fact --> DW_AggDaily
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L16-L150)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
Key components for performance monitoring and metrics:

- OLTP Entities and Indices
  - Location, Weather, Accident, Vehicle, Person with primary keys and selective indexes
  - Foreign keys enforce referential integrity and guide join performance

- Concurrency Control and Locking
  - Pessimistic locking examples (SELECT ... FOR UPDATE, SELECT ... FOR SHARE)
  - Optimistic locking with version columns and stored procedures
  - Table-level locks for bulk operations
  - Deadlock prevention strategies and consistent lock ordering
  - Isolation level demonstrations and lock wait timeout configuration

- Transactions and Stored Procedures
  - Multi-step transactions for registering accidents, adding vehicles and persons
  - Savepoint usage for partial rollback
  - Batch import procedures with error handling

- Data Warehouse Star Schema and Aggregates
  - Dimension tables (Date, Time, Location, Weather, Vehicle, Person, Accident Type)
  - Fact table with foreign keys and measures
  - Bridge tables for many-to-many relationships
  - Aggregate tables for monthly and daily summaries
  - Indexes on FactAccident foreign keys

- ETL Procedures
  - Dimension population procedures (PopulateDimDate, PopulateDimTime)
  - Fact loading procedure (LoadFactAccidents)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L263)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L279)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L16-L320)

## Architecture Overview
The system separates OLTP write operations from OLAP analytics:
- OLTP: High-concurrency inserts and updates for incident reporting
- DW: Periodic ETL loads and aggregate recomputations for reporting

```mermaid
sequenceDiagram
participant Client as "Client Application"
participant OLTP as "OLTP DBMS"
participant DW as "DW DBMS_DW"
participant Proc as "ETL Procedures"
Client->>OLTP : "Register Accident (Transaction)"
OLTP-->>Client : "Success/Failure"
Note over Client,OLTP : "Periodic ETL"
Client->>Proc : "PopulateDimDate(start,end)"
Proc->>DW : "Insert/Update DimDate"
Proc-->>Client : "Completion"
Client->>Proc : "PopulateDimTime()"
Proc->>DW : "Insert/Update DimTime"
Proc-->>Client : "Completion"
Client->>Proc : "LoadFactAccidents()"
Proc->>OLTP : "Select recent Accident rows"
Proc->>DW : "Insert FactAccident rows"
Proc-->>Client : "Completion"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L138-L138)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L320)

## Detailed Component Analysis

### OLTP Transaction Processing Metrics
Focus areas:
- Query execution times for inserts/updates/deletes
- Lock wait times and deadlock frequency
- Throughput (rows/sec) for concurrent operations
- Connection pool saturation and queue times

Recommended metrics:
- Latency percentiles (P50, P95, P99) for:
  - RegisterAccident
  - AddVehicleToAccident
  - AddPersonToAccident
  - UpdateAccidentSeverity
  - BatchImportVehicles
- Lock wait time (seconds) and count of waits per procedure
- Deadlock count per interval
- Active connections vs max connections
- Innodb_row_lock_waits and Innodb_row_lock_time_avg

Monitoring approach:
- Instrument stored procedures with timing wrappers or external profiling
- Track information_schema.innodb_lock_waits and innodb status for deadlocks
- Use SHOW ENGINE INNODB STATUS periodically to capture lock details

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L279)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)

### OLAP Analytical Query Metrics
Focus areas:
- Aggregation performance on FactAccident joined with dimensions
- Scan cost for time-based and location-based analytics
- Bridge table joins for multi-vehicle/multi-person incidents

Recommended metrics:
- Query execution times for:
  - Monthly trends by year/month
  - Accidents by weather category
  - Hotspot analysis by city/road
  - Time-of-day analysis
- Buffer pool hit ratio and page read/write rates
- Sort and temporary table usage
- Aggregate table refresh latency

Monitoring approach:
- Enable slow query log for queries exceeding thresholds
- Use EXPLAIN/ANALYZE to identify index usage and join costs
- Track aggregate table maintenance duration

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L323-L373)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L177-L206)

### ETL Processes Metrics
Focus areas:
- Dimension population durations
- Fact table load volume and latency
- Data quality checks and row counts

Recommended metrics:
- Duration of PopulateDimDate and PopulateDimTime
- Rows inserted into FactAccident per batch
- LoadFactAccidents runtime and affected partitions
- Duplicate key handling and ON DUPLICATE KEY behavior impact

Monitoring approach:
- Wrap ETL procedures with timing and row-count instrumentation
- Compare historical durations to detect regressions
- Verify counts against source tables post-load

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L320)

### Aggregate Table Maintenance Metrics
Focus areas:
- Monthly and daily aggregate refresh cadence
- Recalculation cost and incremental updates
- Storage growth and index fragmentation

Recommended metrics:
- Refresh duration for AggAccidentMonthly and AggAccidentDaily
- Row counts and storage size per aggregate table
- Index scan vs index seek ratios for aggregate queries

Monitoring approach:
- Schedule periodic refresh and measure wall-clock time
- Track aggregate query performance before/after refresh
- Monitor index statistics and auto-analyze settings

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L177-L206)

### System Health Metrics
Focus areas:
- Connection saturation and wait events
- Buffer pool utilization and page life expectations
- Replication lag (if applicable)
- Disk I/O and file system saturation

Recommended metrics:
- Connections active vs max connections
- Innodb_buffer_pool_hit_rate and buffer pool pages
- Innodb_os_log_io and Innodb_os_log_pending_writes
- Table lock contention and row lock waits

Monitoring approach:
- Use performance_schema and information_schema views
- Track global status counters over time
- Correlate with application throughput and latency

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Dependency Analysis
The OLTP and DW schemas are decoupled, with ETL bridging them. Concurrency control and transaction boundaries are crucial for maintaining performance.

```mermaid
graph LR
OLTP["OLTP DBMS"] -- "ETL" --> DW["DW DBMS_DW"]
subgraph "OLTP"
A["Accident"]
L["Location"]
W["Weather"]
V["Vehicle"]
P["Person"]
end
subgraph "DW"
F["FactAccident"]
D1["DimDate"]
D2["DimTime"]
DL["DimLocation"]
DWthr["DimWeather"]
DV["DimVehicle"]
DP["DimPerson"]
DAT["DimAccidentType"]
AM["AggAccidentMonthly"]
AD["AggAccidentDaily"]
end
A --> F
L --> DL
W --> DWthr
V --> DV
P --> DP
F --> D1
F --> D2
F --> DL
F --> DWthr
F --> DAT
F --> DV
F --> DP
F --> AM
F --> AD
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

## Performance Considerations
- Indexing strategy
  - OLTP: Primary keys and selective indexes on frequently filtered columns
  - DW: Foreign key indexes on FactAccident to accelerate joins
- Locking and isolation
  - Keep transactions short; use optimistic locking where conflicts are rare
  - Configure innodb_lock_wait_timeout to fail fast on contention
  - Use consistent lock ordering to prevent deadlocks
- ETL cadence
  - Batch dimension population during off-peak hours
  - Incremental fact loads by time window to limit I/O
- Aggregations
  - Precompute high-cardinality summaries (monthly/daily)
  - Refresh aggregates nightly or hourly depending on SLA
- Query patterns
  - Favor indexed joins and selective filters
  - Use LIMIT and pagination for large result sets

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common performance issues and remedies:

- High lock wait times
  - Symptoms: Increased latency, timeouts, deadlock errors
  - Actions: Review lock ordering, reduce transaction scope, increase innodb_lock_wait_timeout, consider optimistic locking

- Frequent deadlocks
  - Symptoms: Deadlock errors in logs
  - Actions: Enforce consistent lock ordering, retry logic in application, minimize cross-table updates

- Slow analytical queries
  - Symptoms: Long-running aggregations
  - Actions: Verify foreign key indexes on FactAccident, review EXPLAIN plans, pre-aggregate high-cardinality dimensions

- ETL bottlenecks
  - Symptoms: Long dimension loads or fact loads
  - Actions: Batch inserts, disable autocommit during bulk loads, monitor slow query log

- Connection saturation
  - Symptoms: High number of connections, timeouts
  - Actions: Tune connection pool sizes, optimize transaction durations, monitor wait events

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L224-L261)

## Conclusion
Effective performance monitoring requires:
- Instrumenting OLTP transactions and DW analytics
- Tracking lock waits, throughput, and ETL durations
- Establishing baselines and detecting regressions
- Planning capacity based on usage patterns and SLAs
- Implementing alerting and dashboards for proactive operations

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### A. Recommended Metrics Inventory
- OLTP
  - Transaction latency (P50/P95/P99)
  - Lock wait time and count
  - Deadlock count
  - Active connections and pool saturation
- DW
  - Query latency for analytics
  - Aggregate refresh duration
  - Buffer pool hit rate
- ETL
  - Dimension population duration
  - Fact load volume and latency
- System Health
  - Innodb status counters
  - Disk I/O and file system metrics

[No sources needed since this section provides general guidance]

### B. Alerting Strategies
- Threshold-based alerts
  - Latency P99 > threshold
  - Lock wait time > threshold
  - Deadlock count > threshold
  - Aggregate refresh time > SLA
- Trend-based alerts
  - 20% increase in latency over baseline
  - Steady rise in connection usage
- Dashboard recommendations
  - Real-time transaction throughput and latency
  - Lock wait and deadlock counters
  - ETL job runtimes and success rates
  - Aggregate freshness and storage growth

[No sources needed since this section provides general guidance]

### C. Baseline Establishment and Capacity Planning
- Establish baselines during stable periods
- Capture metrics for 2–4 weeks under typical load
- Identify peak usage windows and seasonal patterns
- Plan capacity increases based on projected growth and SLAs

[No sources needed since this section provides general guidance]