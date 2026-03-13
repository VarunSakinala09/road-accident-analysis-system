# Analytical Queries

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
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
This document provides comprehensive guidance for analytical query patterns and examples in the data warehouse for road accident analysis. It covers:
- Query patterns for accident trends by month, weather condition analysis, hotspot location analysis, and time-based patterns
- Join strategies and performance considerations for dimensional queries
- Optimization techniques, indexing, and best practices for analytical workloads
- Guidelines for building custom analytical queries and extending existing patterns for specific business requirements

The system follows a star schema design with dimension tables and fact tables, plus bridge tables for many-to-many relationships and aggregate tables for performance.

## Project Structure
The repository organizes analytical assets around a star schema data warehouse and supporting OLTP schema, along with concurrency control, transactions, and normalization analysis.

```mermaid
graph TB
subgraph "OLTP Schema"
OLTP_DB["DBMS"]
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Data Warehouse"
DW_DB["DBMS_DW"]
D_DATE["DimDate"]
D_TIME["DimTime"]
D_LOC["DimLocation"]
D_WEATHER["DimWeather"]
D_VEH["DimVehicle"]
D_PER["DimPerson"]
D_TYPE["DimAccidentType"]
FACT["FactAccident"]
BR_A_V["BridgeAccidentVehicle"]
BR_A_P["BridgeAccidentPerson"]
AGG_M["AggAccidentMonthly"]
AGG_D["AggAccidentDaily"]
end
OLTP_DB --> DW_DB
ACC --> FACT
LOC --> D_LOC
WEA --> D_WEATHER
VEH --> D_VEH
PER --> D_PER
FACT --> D_DATE
FACT --> D_TIME
FACT --> D_LOC
FACT --> D_WEATHER
FACT --> D_TYPE
FACT --> BR_A_V
FACT --> BR_A_P
FACT --> AGG_M
FACT --> AGG_D
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L320)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
- Dimension tables: Date, Time, Location, Weather, Vehicle, Person, Accident Type
- Fact table: FactAccident with foreign keys to dimensions and measures
- Bridge tables: BridgeAccidentVehicle, BridgeAccidentPerson for many-to-many relationships
- Aggregate tables: AggAccidentMonthly, AggAccidentDaily for precomputed summaries
- Indexes: Optimized indexes on fact table foreign keys and dimension keys
- ETL procedures: PopulateDimDate, PopulateDimTime, LoadFactAccidents

These components support robust analytical queries across time, geography, weather, and incident characteristics.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L320)

## Architecture Overview
The analytical architecture separates operational data (OLTP) from the data warehouse (DW). The DW uses a star schema with slowly changing dimensions and a fact table containing measures. Aggregate tables accelerate common analytical queries.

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

### Star Schema and Dimension Tables
- DimDate: Hierarchical date attributes enabling trend analysis by year/month/quarter/day.
- DimTime: Time-of-day categories and rush-hour flags for temporal analysis.
- DimLocation: Geospatial identifiers, city/district/state, region classification, and traffic density rating.
- DimWeather: Aggregated weather categories (temperature range, precipitation level, visibility, wind) and descriptive category.
- DimVehicle: Vehicle type, make, model, year, derived age category, and category.
- DimPerson: Role, age, age group, sex, and injury severity.
- DimAccidentType: Severity, collision type, road/light conditions, alcohol involvement, and derived category.

These dimensions support slicing and dicing across time, geography, weather, and incident characteristics.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L110)

### Fact Table and Bridge Tables
- FactAccident: Fact table with foreign keys to dimensions, degenerate dimension report_no, and measures (response_time_minutes, estimated_damage, counts of vehicles/persons/injuries/fatalities), plus calculated metrics.
- BridgeAccidentVehicle: Links accidents to vehicles with counts.
- BridgeAccidentPerson: Links accidents to persons with counts.

These structures enable efficient joins and aggregations for analytical reporting.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L174)

### Aggregate Tables
- AggAccidentMonthly: Pre-aggregated by year-month, location_key, and accident_type_key with totals and averages.
- AggAccidentDaily: Pre-aggregated by date_key and location_key with counts.

Aggregate tables significantly improve query performance for common roll-ups.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L177-L206)

### Indexes and ETL Procedures
- Indexes on FactAccident foreign keys optimize join performance.
- ETL procedures:
  - PopulateDimDate: Builds DimDate entries for a date range.
  - PopulateDimTime: Builds DimTime entries for all minutes in a day.
  - LoadFactAccidents: Loads facts from OLTP to DW with dimension lookups and counts.

These components underpin reliable and performant analytical queries.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L209-L320)

### Analytical Query Patterns

#### 1. Accident Trends by Month
- Purpose: Analyze monthly accident volumes, fatalities, and average damage.
- Pattern: Join FactAccident to DimDate, group by year and month, aggregate counts and sums/averages.
- Expected outcomes: Seasonal trends, growth/decline patterns, and cost impact over time.

```mermaid
sequenceDiagram
participant Q as "Query"
participant F as "FactAccident"
participant D as "DimDate"
Q->>F : "Select measures"
Q->>D : "Join on date_key"
Q->>Q : "Group by year, month"
Q-->>Q : "Aggregate totals and averages"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L337)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L337)

#### 2. Weather Condition Analysis
- Purpose: Understand how weather impacts accident frequency and severity.
- Pattern: Join FactAccident to DimWeather, group by weather category, compute counts and averages.
- Expected outcomes: Risk profiles by weather category, correlation with injuries and response times.

```mermaid
sequenceDiagram
participant Q as "Query"
participant F as "FactAccident"
participant W as "DimWeather"
Q->>F : "Select measures"
Q->>W : "Join on weather_key"
Q->>Q : "Group by weather_category"
Q-->>Q : "Aggregate counts and averages"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L339-L348)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L339-L348)

#### 3. Hotspot Location Analysis
- Purpose: Identify locations with high accident rates for targeted interventions.
- Pattern: Join FactAccident to DimLocation, group by city and road_name, filter with HAVING, order by count.
- Expected outcomes: Top hotspots, spatial risk maps, and infrastructure prioritization signals.

```mermaid
sequenceDiagram
participant Q as "Query"
participant F as "FactAccident"
participant L as "DimLocation"
Q->>F : "Count accidents"
Q->>L : "Join on location_key"
Q->>Q : "Group by city, road_name"
Q->>Q : "HAVING count > threshold"
Q-->>Q : "Order by count desc"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L350-L361)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L350-L361)

#### 4. Time-Based Patterns
- Purpose: Examine daily and temporal patterns in accident occurrence.
- Pattern: Join FactAccident to DimTime, group by time_of_day, compute counts and averages.
- Expected outcomes: Rush hour spikes, night-time risks, and resource deployment insights.

```mermaid
sequenceDiagram
participant Q as "Query"
participant F as "FactAccident"
participant T as "DimTime"
Q->>F : "Select measures"
Q->>T : "Join on time_key"
Q->>Q : "Group by time_of_day"
Q-->>Q : "Aggregate counts and averages"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L363-L372)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L363-L372)

### Advanced Analytical Scenarios and Aggregation Patterns
- Multi-dimensional slices: Combine time, location, weather, and type dimensions to explore cross-cutting trends.
- Drill-down and roll-up: Use grouping sets or multiple GROUP BY variants to move between granular and summary views.
- Ranking and top-N: Use window functions or ORDER BY with LIMIT to surface top hotspots or worst-performing regions.
- Trend analysis: Use moving averages or period-over-period comparisons on monthly aggregates.
- Attribution analysis: Link vehicle and person characteristics to incident outcomes using bridge tables.

[No sources needed since this section synthesizes patterns from earlier sections]

### Reporting Requirements and Extensions
- Executive dashboards: Use aggregate tables for fast KPIs (counts, totals, averages).
- Ad-hoc exploration: Leverage star schema joins for flexible slicing and dicing.
- Historical comparisons: Extend monthly aggregates with prior-year comparisons.
- Geographic reporting: Enrich location dimensions with region and density ratings for regional analyses.

[No sources needed since this section provides conceptual guidance]

## Dependency Analysis
The analytical workload depends on:
- DW star schema and indexes for fast joins and aggregations
- Aggregate tables for precomputed roll-ups
- ETL procedures to populate dimensions and facts
- OLTP schema relationships for source data integrity

```mermaid
graph LR
ACC["Accident (OLTP)"] --> |ETL| FACT["FactAccident (DW)"]
LOC["Location (OLTP)"] --> |ETL| DLOC["DimLocation (DW)"]
WEA["Weather (OLTP)"] --> |ETL| DWEA["DimWeather (DW)"]
FACT --> |joins| DDATE["DimDate"]
FACT --> |joins| DTIME["DimTime"]
FACT --> |joins| DLOC
FACT --> |joins| DWEA
FACT --> |joins| DTYPE["DimAccidentType"]
FACT --> |bridge| BRV["BridgeAccidentVehicle"]
FACT --> |bridge| BRP["BridgeAccidentPerson"]
FACT --> |aggregates| AGGM["AggAccidentMonthly"]
FACT --> |aggregates| AGGD["AggAccidentDaily"]
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L320)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Performance Considerations
- Index utilization:
  - Ensure FactAccident foreign keys are indexed for join performance.
  - Maintain indexes on dimension keys used in filters and joins.
- Join strategies:
  - Prefer equi-joins on surrogate keys for predictable cardinality.
  - Use semi-joins or EXISTS for existence checks to reduce row counts early.
- Aggregation optimization:
  - Use aggregate tables for common roll-ups to avoid expensive scans.
  - Materialize frequently accessed slices (monthly/location/type).
- Query patterns:
  - Filter early with WHERE clauses on date/time ranges.
  - Limit projections to required columns to reduce I/O.
- Dimension design:
  - Keep dimension tables normalized to minimize storage and update overhead.
  - Use degenerate dimensions (e.g., report_no) sparingly and only when necessary.
- ETL performance:
  - Batch loads with minimal transaction overhead.
  - Use staging areas and bulk insert operations for large datasets.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Locking and concurrency:
  - Use appropriate isolation levels for analytical reads to avoid blocking.
  - Apply SELECT ... FOR SHARE for consistent reads without exclusive locks.
  - Monitor lock waits and deadlocks using information schema tables.
- Transaction handling:
  - Wrap analytical updates in transactions with proper error handling.
  - Use optimistic locking for low-conflict scenarios to reduce contention.
- Deadlock prevention:
  - Access tables in a consistent order across sessions.
  - Keep transactions short and commit promptly.
- Performance diagnostics:
  - Verify index usage with EXPLAIN plans.
  - Confirm that aggregate tables are being leveraged for common queries.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L1-L279)

## Conclusion
The star schema design, combined with aggregate tables and optimized indexes, enables efficient analytical queries across time, geography, weather, and incident characteristics. By leveraging the provided patterns and best practices—filter early, join efficiently, and use aggregates—you can build robust, scalable analytical solutions tailored to business needs.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### A. Sample Data and Relationships
Sample data demonstrates relationships among Location, Weather, Accident, Vehicle, and Person entities, validating join patterns and providing realistic values for testing analytical queries.

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

### B. Normalization Analysis
The OLTP schema is verified to be in Third Normal Form, balancing normalization principles with practical query performance considerations. This foundation supports reliable dimensional modeling in the data warehouse.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)