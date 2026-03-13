# Fact Table

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
This document provides comprehensive documentation for the FactAccident fact table in the star schema design for the Integrated Road Accident Analysis System. It explains the central fact table structure, its relationships to dimension tables, degenerate dimensions, and measure columns. It also covers the fact table’s role as the core analytical table containing accident metrics and calculated measures, along with foreign key constraints, data types, and business rules. The document includes examples of fact table population through ETL processes, query patterns for analytical reporting, performance optimization strategies, maintenance practices, data integrity checks, and aggregation strategies for large-scale analytical queries.

## Project Structure
The star schema design organizes data into dimension tables and a central fact table. The FactAccident table captures incident-level facts and links to seven dimension tables: Date, Time, Location, Weather, Vehicle, Person, and Accident Type. Many-to-many relationships are bridged using two bridge tables: BridgeAccidentVehicle and BridgeAccidentPerson. Aggregate tables are provided for monthly and daily summaries to accelerate analytical queries.

```mermaid
graph TB
subgraph "Star Schema"
F["FactAccident"]
D1["DimDate"]
D2["DimTime"]
D3["DimLocation"]
D4["DimWeather"]
D5["DimVehicle"]
D6["DimPerson"]
D7["DimAccidentType"]
B1["BridgeAccidentVehicle"]
B2["BridgeAccidentPerson"]
A1["AggAccidentMonthly"]
A2["AggAccidentDaily"]
end
F --> D1
F --> D2
F --> D3
F --> D4
F --> D7
F --> B1
F --> B2
B1 --> D5
B2 --> D6
A1 --> D1
A1 --> D3
A1 --> D7
A2 --> D1
A2 --> D3
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L181-L206)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L111-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L152-L206)

## Core Components
The FactAccident table serves as the central analytical fact table. It includes:
- Primary key: auto-incremented integer identifier
- Foreign keys linking to dimension tables (date_key, time_key, location_key, weather_key, accident_type_key)
- Degenerate dimension: report_no (incident report number)
- Measures: response_time_minutes, estimated_damage, num_vehicles_involved, num_persons_involved, num_injured, num_fatalities
- Calculated measures: severity_score, economic_impact_score
- Metadata: etl_timestamp, source_system

Key constraints and indexes:
- Foreign key constraints enforce referential integrity to dimension tables
- Indexes on date_key, location_key, weather_key, and accident_type_key optimize analytical queries
- Unique constraint on report_no in the source Accident table ensures uniqueness for degenerate dimension mapping

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)

## Architecture Overview
The FactAccident table sits at the center of the star schema, connecting to dimension tables and bridging many-to-many relationships. The ETL process loads FactAccident from the source Accident table, joining with dimension tables to normalize and enrich the data. Aggregate tables provide precomputed summaries for common analytical workloads.

```mermaid
sequenceDiagram
participant OLTP as "Source OLTP"
participant ETL as "ETL Procedure"
participant DW as "Data Warehouse"
participant DIM as "Dimension Tables"
participant FACT as "FactAccident"
OLTP->>ETL : "Accident records"
ETL->>DIM : "Lookup date_key/time_key/location_key/weather_key/accident_type_key"
DIM-->>ETL : "Dimension keys"
ETL->>FACT : "Insert normalized fact rows"
FACT-->>DW : "Fact table populated"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L289-L318)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

## Detailed Component Analysis

### FactAccident Table Structure
- Primary key: accident_key (auto-increment)
- Foreign keys:
  - date_key → DimDate
  - time_key → DimTime
  - location_key → DimLocation
  - weather_key → DimWeather
  - accident_type_key → DimAccidentType
- Degenerate dimension: report_no (maps to source Accident.report_no)
- Measures:
  - response_time_minutes (integer minutes)
  - estimated_damage (decimal currency)
  - num_vehicles_involved (integer)
  - num_persons_involved (integer)
  - num_injured (integer)
  - num_fatalities (integer)
- Calculated measures:
  - severity_score (integer derived metric)
  - economic_impact_score (decimal derived metric)
- Metadata:
  - etl_timestamp (default current timestamp)
  - source_system (default DBMS_OLTP)

Business rules and constraints:
- Non-null foreign keys except weather_key (nullable to support missing weather data)
- Degenerate dimension report_no must be unique per fact row (ensures one fact row per report)
- Calculated measures are derived from base measures and dimension attributes
- ETL procedure filters recent records to support incremental loads

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

### Dimension Relationships
The FactAccident table connects to seven dimension tables:
- DimDate: calendar and time-related attributes
- DimTime: time-of-day categorization
- DimLocation: geographic and administrative attributes
- DimWeather: meteorological conditions
- DimAccidentType: severity, collision type, road/light conditions, and derived categories

These relationships enable multi-dimensional analysis across time, geography, weather, and accident characteristics.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

### Bridge Tables for Many-to-Many Relationships
Because one accident can involve multiple vehicles and people, the design uses bridge tables:
- BridgeAccidentVehicle: links accident_key to vehicle_key with vehicle_count
- BridgeAccidentPerson: links accident_key to person_key with person_count

These bridges preserve granularity for analytical queries while maintaining the star schema’s simplicity.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)

### Aggregate Tables for Performance
Two aggregate tables accelerate common analytical queries:
- AggAccidentMonthly: groups by year_month, location_key, and accident_type_key with totals and averages
- AggAccidentDaily: groups by date_key and location_key with counts and totals

These aggregates reduce query cost for frequently accessed rollups.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L181-L206)

### ETL Population of FactAccident
The ETL stored procedure LoadFactAccidents performs the following steps:
- Extracts from the source Accident table
- Joins with DimLocation (current location), DimWeather, and DimAccidentType
- Converts occurred_at to date_key and time_key using date and time dimension keys
- Inserts normalized rows into FactAccident with measures and degenerate dimension report_no
- Filters to recent records for incremental loads

```mermaid
flowchart TD
Start(["ETL Start"]) --> Select["Select from source Accident"]
Select --> JoinLoc["Join DimLocation (is_current)"]
JoinLoc --> JoinWea["Join DimWeather"]
JoinWea --> JoinType["Join DimAccidentType"]
JoinType --> ConvertKeys["Convert occurred_at to date_key/time_key"]
ConvertKeys --> Insert["Insert into FactAccident"]
Insert --> Filter["Filter recent records"]
Filter --> End(["ETL Complete"])
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L289-L318)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L289-L318)

### Query Patterns for Analytical Reporting
Common analytical queries leverage the star schema:
- Trend analysis by month using DimDate
- Impact by weather category using DimWeather
- Hotspot analysis by city and road using DimLocation
- Time-based patterns using DimTime

Example query patterns are included in the star schema design script for monthly trends, weather impact, location hotspots, and time-of-day patterns.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L372)

### Data Types and Business Rules
- Data types:
  - Keys: integers (primary and foreign keys)
  - Measures: integers and decimals
  - Degenerate dimension: string (report_no)
  - Metadata: datetime and string
- Business rules:
  - report_no is unique per fact row
  - weather_key may be null to accommodate missing weather data
  - Calculated measures are derived from base measures and dimension attributes
  - ETL filters recent records for incremental loads

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)

## Dependency Analysis
The FactAccident table depends on dimension tables and is referenced by bridge tables. The ETL procedure depends on the source Accident table and dimension tables. Aggregate tables depend on FactAccident and dimension tables.

```mermaid
graph LR
ACC["Accident (source)"] --> |ETL| FACT["FactAccident"]
DIM1["DimDate"] --> |FK| FACT
DIM2["DimTime"] --> |FK| FACT
DIM3["DimLocation"] --> |FK| FACT
DIM4["DimWeather"] --> |FK| FACT
DIM5["DimAccidentType"] --> |FK| FACT
FACT --> |bridge| BR1["BridgeAccidentVehicle"]
FACT --> |bridge| BR2["BridgeAccidentPerson"]
FACT --> |aggregates| AGG1["AggAccidentMonthly"]
FACT --> |aggregates| AGG2["AggAccidentDaily"]
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L181-L206)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L157-L174)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L181-L206)

## Performance Considerations
Indexing strategy:
- Indexes on date_key, location_key, weather_key, and accident_type_key improve join performance for analytical queries.

Aggregate tables:
- AggAccidentMonthly and AggAccidentDaily precompute common rollups, reducing query cost for frequent analytics.

ETL optimization:
- ETL filters recent records to minimize data volume and improve throughput.

Concurrency control:
- Transactions ensure atomicity for inserts and updates.
- Locking strategies (pessimistic and optimistic) prevent conflicts and deadlocks.
- Isolation levels balance consistency and performance.

Monitoring:
- Information schema views help diagnose lock waits and monitor lock status.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L181-L206)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L137-L138)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Troubleshooting Guide
Common issues and resolutions:
- Missing dimension keys:
  - Verify that DimLocation is_current is true for the target location
  - Confirm DimWeather and DimAccidentType mappings match source attributes
- Data quality checks:
  - Validate report_no uniqueness to ensure one fact row per report
  - Check for null weather_key when weather data is unavailable
- ETL failures:
  - Review ETL procedure logs and recent record filtering
  - Ensure dimension tables are populated before FactAccident ETL
- Concurrency problems:
  - Use appropriate isolation levels and locking strategies
  - Monitor lock waits and adjust lock wait timeouts
- Deadlock prevention:
  - Apply consistent lock ordering across tables
  - Keep transactions short and commit promptly

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L310-L317)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The FactAccident fact table is the analytical core of the star schema, capturing incident-level metrics and linking to dimension tables for multi-dimensional analysis. Its design balances normalization, performance, and maintainability through foreign keys, indexes, aggregate tables, and robust ETL procedures. Proper indexing, ETL filtering, and concurrency control ensure reliable performance for large-scale analytical queries. Regular data integrity checks and monitoring practices support ongoing system reliability.

## Appendices

### ER Diagram Context
The star schema aligns with the ER diagram showing relationships among Location, Weather, Accident, Vehicle, and Person entities. FactAccident consolidates these relationships into a single analytical fact table.

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

### Sample Data Context
Sample data demonstrates the structure of source tables and relationships, supporting understanding of how FactAccident is populated from the source Accident table.

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L31-L75)