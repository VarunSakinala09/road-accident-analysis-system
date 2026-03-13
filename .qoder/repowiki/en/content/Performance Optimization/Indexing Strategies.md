# Indexing Strategies

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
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
This document provides a comprehensive guide to indexing strategies for the Road Accident Analysis System. It focuses on the star schema implementation, covering primary keys, foreign key indexes, and composite indexes used in dimensional modeling. It explains the rationale behind specific index choices such as idx_fact_date, idx_fact_location, idx_fact_weather, and idx_fact_type, and outlines OLTP and OLAP indexing strategies. It also addresses spatial indexing considerations for geographic data in the DimLocation table, and covers index maintenance, statistics updates, and performance impact analysis. Practical examples of index usage in analytical queries are included to demonstrate how proper index selection optimizes query performance.

## Project Structure
The repository organizes the system around a star schema for analytics and a normalized OLTP schema for operational data. Key files include:
- Star schema definition and indexes for the data warehouse
- OLTP schema with indexes and foreign keys
- Concurrency control and locking strategies
- Transaction examples demonstrating OLTP operations
- ER diagram illustrating entity relationships
- Sample data for testing and verification

```mermaid
graph TB
subgraph "Data Warehouse"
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
subgraph "OLTP"
O1["Accident"]
O2["Location"]
O3["Weather"]
O4["Vehicle"]
O5["Person"]
end
F --> D1
F --> D2
F --> D3
F --> D4
F --> D7
B1 --> F
B1 --> D5
B2 --> F
B2 --> D6
A1 --> F
A2 --> F
O1 --> O2
O1 --> O3
O4 --> O1
O5 --> O1
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L174)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L126)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Core Components
This section outlines the star schema components and their indexing foundations, including primary keys, foreign keys, and indexes used to optimize query performance.

- FactAccident
  - Primary key: accident_key
  - Foreign keys: date_key, time_key, location_key, weather_key, accident_type_key
  - Indexes: idx_fact_date, idx_fact_location, idx_fact_weather, idx_fact_type
  - Purpose: central fact table for aggregating measures and linking to dimension tables

- Dimension Tables
  - DimDate: date_key (PK)
  - DimTime: time_key (PK)
  - DimLocation: location_key (PK), includes spatial fields (latitude, longitude)
  - DimWeather: weather_key (PK)
  - DimVehicle: vehicle_key (PK)
  - DimPerson: person_key (PK)
  - DimAccidentType: accident_type_key (PK)

- Bridge Tables
  - BridgeAccidentVehicle: composite PK (accident_key, vehicle_key)
  - BridgeAccidentPerson: composite PK (accident_key, person_key)

- Aggregate Tables
  - AggAccidentMonthly: composite PK (year_month, location_key, accident_type_key)
  - AggAccidentDaily: composite PK (date_key, location_key)

- OLTP Tables with Indexes
  - Location: indexes on latitude, longitude, city, state
  - Weather: indexes on observed_at, latitude, longitude
  - Accident: indexes on occurred_at, severity, location_id, weather_id
  - Vehicle: indexes on accident_id, vehicle_type
  - Person: indexes on accident_id, role

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L216)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L126)

## Architecture Overview
The system separates OLTP and Data Warehouse concerns:
- OLTP schema supports high-concurrency insert/update/delete operations with indexes optimized for transactional queries.
- Data Warehouse schema supports analytical queries with star schema and indexes optimized for joins and aggregations.

```mermaid
graph TB
subgraph "OLTP Layer"
OLTP_Accident["Accident"]
OLTP_Location["Location"]
OLTP_Weather["Weather"]
OLTP_Vehicle["Vehicle"]
OLTP_Person["Person"]
end
subgraph "DW Layer"
DW_FactAccident["FactAccident"]
DW_DimDate["DimDate"]
DW_DimTime["DimTime"]
DW_DimLocation["DimLocation"]
DW_DimWeather["DimWeather"]
DW_DimVehicle["DimVehicle"]
DW_DimPerson["DimPerson"]
DW_DimAccidentType["DimAccidentType"]
DW_BridgeAV["BridgeAccidentVehicle"]
DW_BridgeAP["BridgeAccidentPerson"]
DW_AggMonthly["AggAccidentMonthly"]
DW_AggDaily["AggAccidentDaily"]
end
OLTP_Accident --> OLTP_Location
OLTP_Accident --> OLTP_Weather
OLTP_Vehicle --> OLTP_Accident
OLTP_Person --> OLTP_Accident
DW_FactAccident --> DW_DimDate
DW_FactAccident --> DW_DimTime
DW_FactAccident --> DW_DimLocation
DW_FactAccident --> DW_DimWeather
DW_FactAccident --> DW_DimAccidentType
DW_BridgeAV --> DW_FactAccident
DW_BridgeAV --> DW_DimVehicle
DW_BridgeAP --> DW_FactAccident
DW_BridgeAP --> DW_DimPerson
DW_AggMonthly --> DW_FactAccident
DW_AggDaily --> DW_FactAccident
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L216)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L126)

## Detailed Component Analysis

### FactAccident Indexes: idx_fact_date, idx_fact_location, idx_fact_weather, idx_fact_type
These indexes are created on FactAccident to accelerate joins with dimension tables and improve analytical query performance.

- idx_fact_date on date_key
  - Rationale: Accelerates time-series analytics and joins with DimDate
  - Typical queries: trend analysis by year/month/day

- idx_fact_location on location_key
  - Rationale: Supports location-based analytics and hotspot detection
  - Typical queries: accidents by city/road_name, spatial aggregations

- idx_fact_weather on weather_key
  - Rationale: Enables weather-condition analysis
  - Typical queries: accidents under specific weather categories

- idx_fact_type on accident_type_key
  - Rationale: Supports classification-based analytics
  - Typical queries: severity and collision-type breakdowns

```mermaid
sequenceDiagram
participant BI as "Analytics Tool"
participant FA as "FactAccident"
participant DL as "DimLocation"
participant DD as "DimDate"
participant DW as "DimWeather"
participant DAT as "DimAccidentType"
BI->>FA : "SELECT ... FROM FactAccident"
FA->>DL : "JOIN DimLocation ON location_key"
FA->>DD : "JOIN DimDate ON date_key"
FA->>DW : "JOIN DimWeather ON weather_key"
FA->>DAT : "JOIN DimAccidentType ON accident_type_key"
FA-->>BI : "Aggregated results"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)

### OLTP Indexes and Foreign Keys
OLTP tables include indexes optimized for transactional workloads and referential integrity enforced by foreign keys.

- Location
  - Indexes: idx_location_coords (latitude, longitude), idx_location_city, idx_location_state
  - Rationale: Spatial and administrative queries; supports geospatial filtering and city/state lookups

- Weather
  - Indexes: idx_weather_time, idx_weather_location (latitude, longitude)
  - Rationale: Temporal filtering and spatial correlation with accidents

- Accident
  - Indexes: idx_accident_time, idx_accident_severity, idx_accident_location, idx_accident_weather
  - Rationale: Operational reporting and incident triage

- Vehicle and Person
  - Indexes: idx_vehicle_accident, idx_vehicle_type; idx_person_accident, idx_person_role
  - Rationale: Efficient joins for incident details and categorization

- Foreign Keys
  - Accident references Location and Weather
  - Vehicle and Person reference Accident
  - Enforce referential integrity and cascade updates/deletes

```mermaid
erDiagram
LOCATION ||--o{ ACCIDENT : "has"
WEATHER ||--o{ ACCIDENT : "describes"
ACCIDENT ||--o{ VEHICLE : "involves"
ACCIDENT ||--o{ PERSON : "involves"
LOCATION {
int location_id PK
decimal latitude
decimal longitude
string city
string state
}
WEATHER {
int weather_id PK
datetime observed_at
decimal latitude
decimal longitude
}
ACCIDENT {
int accident_id PK
string report_no UK
datetime occurred_at
int location_id FK
string severity
int weather_id FK
}
VEHICLE {
int vehicle_id PK
int accident_id FK
string vehicle_type
}
PERSON {
int person_id PK
int accident_id FK
string role
}
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L126)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L126)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

### Spatial Indexing Considerations for DimLocation
DimLocation contains geographic data (latitude, longitude) and WKT fields. While the star schema does not define explicit spatial indexes, the OLTP Location table includes a composite index on latitude and longitude. For advanced spatial analytics, consider:
- Using database-native spatial indexes (e.g., spatial extensions) for proximity queries
- Maintaining WKT for geometric operations
- Ensuring consistent coordinate systems and precision

Practical guidance:
- Prefer composite indexes on (latitude, longitude) for OLTP spatial lookups
- For DW, consider materialized spatial summaries or aggregated grids for hotspot analysis
- Align spatial indexes with analytical predicates (within bounding boxes, nearest neighbors)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L46-L63)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L27)

### Covering Indexes for Frequently Accessed Columns
Covering indexes can eliminate table lookups by including all needed columns in the index key. Recommended candidates:
- FactAccident: include frequently projected columns (e.g., report_no, response_time_minutes, num_vehicles_involved) in composite indexes to avoid key lookups
- DimLocation: include commonly selected columns (city, road_name) for location-centric queries
- DimWeather: include weather_category and related metrics for weather-condition analysis
- DimAccidentType: include severity and collision_type for classification analytics

Implementation approach:
- Evaluate query patterns from analytical reports and ETL loads
- Measure index selectivity and storage overhead
- Test with EXPLAIN to confirm index usage

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L126)

### Index Maintenance, Statistics, and Performance Impact
Index maintenance and statistics updates are essential for sustained performance:
- Statistics updates: Periodically refresh table and index statistics to support optimal query plans
- Index rebuild/reorganize: Rebuild fragmented indexes after significant data changes
- Monitoring: Track index usage with database profiling tools and adjust based on workload evolution
- Cost-benefit analysis: Weigh write overhead against read performance gains

Concurrency considerations:
- Use appropriate isolation levels and locking strategies to minimize index contention
- Apply optimistic locking for low-conflict scenarios where feasible
- Ensure consistent lock ordering to prevent deadlocks during bulk operations

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L174)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

### Practical Examples of Index Usage in Analytical Queries
Analytical queries commonly leverage the star schema and indexes. Representative examples:
- Trend analysis by month: Join FactAccident with DimDate using idx_fact_date
- Weather-condition analysis: Join FactAccident with DimWeather using idx_fact_weather
- Hotspot analysis by location: Join FactAccident with DimLocation using idx_fact_location
- Time-of-day analysis: Join FactAccident with DimTime using idx_fact_time

```mermaid
flowchart TD
Start(["Query Execution"]) --> SelectTables["Select FactAccident and Dimensions"]
SelectTables --> JoinDate["Join DimDate on date_key<br/>Using idx_fact_date"]
SelectTables --> JoinLocation["Join DimLocation on location_key<br/>Using idx_fact_location"]
SelectTables --> JoinWeather["Join DimWeather on weather_key<br/>Using idx_fact_weather"]
SelectTables --> JoinType["Join DimAccidentType on accident_type_key<br/>Using idx_fact_type"]
JoinDate --> GroupBy["Group By Time/Location/Weather"]
JoinLocation --> GroupBy
JoinWeather --> GroupBy
JoinType --> GroupBy
GroupBy --> Aggregations["Compute Metrics"]
Aggregations --> Output(["Return Results"])
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L372)

## Dependency Analysis
This section maps dependencies among tables and indexes to understand their impact on query performance and maintenance.

```mermaid
graph TB
FA["FactAccident"]
DD["DimDate"]
DT["DimTime"]
DL["DimLocation"]
DW["DimWeather"]
DAT["DimAccidentType"]
FA --> DD
FA --> DT
FA --> DL
FA --> DW
FA --> DAT
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L144-L149)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L144-L149)

## Performance Considerations
- OLTP vs OLAP trade-offs:
  - OLTP prioritizes fast inserts/updates with minimal index overhead
  - DW prioritizes read-heavy analytical queries with extensive join indexes
- Index granularity:
  - Composite indexes for multi-column predicates
  - Separate single-column indexes for selective filters
- Storage and maintenance:
  - Monitor index size growth and fragmentation
  - Schedule maintenance windows for rebuilds
- Query optimization:
  - Use EXPLAIN to validate index usage
  - Adjust index coverage to include frequently projected columns (covering indexes)
  - Align indexes with analytical predicates and grouping keys

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Slow analytical queries:
  - Verify existence and effectiveness of join indexes (idx_fact_date, idx_fact_location, etc.)
  - Confirm statistics are current and query plans reflect index usage
- Lock contention during ETL:
  - Review isolation levels and locking strategies
  - Ensure consistent lock ordering to avoid deadlocks
- Spatial query performance:
  - Confirm spatial indexes exist on OLTP Location and consider native spatial indexes
  - Validate coordinate precision and consistency

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
Proper indexing in the Road Accident Analysis System requires a balanced approach tailored to both OLTP and OLAP workloads. The star schema relies on foreign key indexes on FactAccident to accelerate joins, while OLTP tables benefit from indexes supporting transactional queries. Spatial indexing considerations should align with analytical needs, and maintenance procedures must keep statistics current and indexes healthy. By validating index usage with EXPLAIN and continuously monitoring performance, the system can achieve efficient query execution across operational and analytical scenarios.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices
- Sample data insertion demonstrates realistic data volumes and relationships for testing index performance.
- Transaction examples illustrate OLTP operations that influence index usage and concurrency.

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L176)