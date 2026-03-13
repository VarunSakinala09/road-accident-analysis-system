# Query Optimization

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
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
This document focuses on query optimization techniques for the Road Accident Analysis System, emphasizing star schema design, dimensional modeling, and practical optimization strategies. It covers:
- Query execution plan analysis and EXPLAIN usage
- Join optimization strategies for fact and dimension tables
- Subquery elimination techniques
- Query rewriting and index utilization
- Cost-based optimization approaches tailored to the dimensional model
- Practical examples of optimized analytical queries from the star schema

## Project Structure
The repository organizes the system around:
- A star schema data warehouse with dimension and fact tables, plus bridge tables and aggregates
- An operational OLTP schema with normalized entities and indexes
- Stored procedures for ETL and concurrency control
- ER diagram documentation and normalization analysis

```mermaid
graph TB
subgraph "Operational OLTP"
OLTP_Accident["Accident"]
OLTP_Location["Location"]
OLTP_Weather["Weather"]
OLTP_Vehicle["Vehicle"]
OLTP_Person["Person"]
end
subgraph "Data Warehouse"
DW_Fact["FactAccident"]
DW_Date["DimDate"]
DW_Time["DimTime"]
DW_Location["DimLocation"]
DW_Weather["DimWeather"]
DW_AccType["DimAccidentType"]
DW_Vehicle["DimVehicle"]
DW_Person["DimPerson"]
DW_BridgeAV["BridgeAccidentVehicle"]
DW_BridgeAP["BridgeAccidentPerson"]
DW_AggM["AggAccidentMonthly"]
DW_AggD["AggAccidentDaily"]
end
OLTP_Accident --> DW_Fact
OLTP_Location --> DW_Location
OLTP_Weather --> DW_Weather
DW_Fact --> DW_Date
DW_Fact --> DW_Time
DW_Fact --> DW_Location
DW_Fact --> DW_Weather
DW_Fact --> DW_AccType
DW_Fact --> DW_BridgeAV
DW_Fact --> DW_BridgeAP
DW_Fact --> DW_AggM
DW_Fact --> DW_AggD
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L102)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)

## Core Components
- Star schema design with a central fact table and dimensional tables
- Bridge tables to support many-to-many relationships
- Aggregate tables for precomputed summaries
- Indexes on foreign keys and frequently filtered columns
- Stored procedures for ETL and concurrency control

Key optimization-relevant elements:
- Fact table foreign keys align with dimension primary keys
- Indexes on FactAccident foreign keys improve join performance
- Aggregates reduce runtime computation for common analytics
- Stored procedures encapsulate ETL logic and join patterns

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L216)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)

## Architecture Overview
The system follows a classic dimensional model:
- Fact table FactAccident stores measures and links to dimension tables via surrogate keys
- Dimension tables normalize descriptive attributes and include derived attributes
- Bridge tables resolve many-to-many relationships between fact and dimension entities
- Aggregate tables accelerate time-series and grouping analytics

```mermaid
erDiagram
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
FACTACCIDENT {
int accident_key PK
int date_key FK
int time_key FK
int location_key FK
int weather_key FK
int accident_type_key FK
string report_no
int response_time_minutes
decimal estimated_damage
int num_vehicles_involved
int num_persons_involved
int num_injured
int num_fatalities
int severity_score
decimal economic_impact_score
datetime etl_timestamp
string source_system
}
DIMDATE {
int date_key PK
date full_date
tinyint day_of_week
varchar day_name
tinyint day_of_month
smallint day_of_year
tinyint week_of_year
tinyint month_number
varchar month_name
tinyint quarter
smallint year_number
tinyint fiscal_quarter
boolean is_weekend
boolean is_holiday
varchar holiday_name
}
DIMTIME {
int time_key PK
time full_time
tinyint hour
tinyint minute
tinyint second
char am_pm
varchar time_of_day
boolean is_rush_hour
}
DIMLOCATION {
int location_key PK
int location_id
decimal latitude
decimal longitude
varchar wkt
varchar road_name
varchar city
varchar district
varchar state
varchar postal_code
varchar region
varchar traffic_density_rating
date effective_date
date expiration_date
boolean is_current
}
DIMWEATHER {
int weather_key PK
int weather_id
varchar temp_range
varchar precipitation_level
varchar visibility_level
varchar wind_level
varchar weather_category
varchar weather_desc
}
DIMACCIDENTTYPE {
int accident_type_key PK
varchar severity
varchar collision_type
varchar road_condition
varchar light_condition
boolean alcohol_involved
varchar accident_category
}
BRIDGEACCIDENTVEHICLE {
int accident_key
int vehicle_key
int vehicle_count
}
BRIDGEACCIDENTPERSON {
int accident_key
int person_key
int person_count
}
AGGACCIDENTMONTHLY {
int year_month
int location_key
int accident_type_key
int total_accidents
int total_injured
int total_fatalities
decimal total_damage
decimal avg_response_time
}
AGGACCIDENTDAILY {
int date_key
int location_key
int accident_count
int injured_count
int fatality_count
int vehicle_count
}
ACCIDENT ||--o{ FACTACCIDENT : "links to"
LOCATION ||--o{ FACTACCIDENT : "links to"
WEATHER ||--o{ FACTACCIDENT : "links to"
DIMDATE ||--||o{ FACTACCIDENT : "links to"
DIMTIME ||--||o{ FACTACCIDENT : "links to"
DIMLOCATION ||--||o{ FACTACCIDENT : "links to"
DIMWEATHER ||--||o{ FACTACCIDENT : "links to"
DIMACCIDENTTYPE ||--||o{ FACTACCIDENT : "links to"
FACTACCIDENT ||--o{ BRIDGEACCIDENTVEHICLE : "links to"
FACTACCIDENT ||--o{ BRIDGEACCIDENTPERSON : "links to"
FACTACCIDENT ||--o{ AGGACCIDENTMONTHLY : "aggregates"
FACTACCIDENT ||--o{ AGGACCIDENTDAILY : "aggregates"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L216)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L102)

## Detailed Component Analysis

### Star Schema and Fact-Dimension Joins
- FactAccident references dimension tables via surrogate keys aligned to dimension primary keys
- Indexes on FactAccident foreign keys improve join performance
- Bridge tables support many-to-many relationships without violating normalization

Optimization strategies:
- Prefer equi-joins on surrogate keys
- Filter early using WHERE clauses on dimension attributes
- Use aggregate tables for time-based rollups to avoid expensive GROUP BY operations

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)

### ETL Stored Procedures and Join Patterns
- ETL procedure demonstrates typical star schema join patterns from OLTP to dimensional model
- Uses LEFT JOINs to preserve facts even when dimension matches are not available
- Applies filters on dimension attributes (e.g., current location flag) to reduce cardinality

Optimization insights:
- Ensure dimension tables are populated before loading facts
- Use indexes on dimension join keys and filtering columns
- Consider partitioning or staging for large ETL batches

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

### Aggregate Tables for Performance
- Aggregated monthly and daily summaries precompute counts and metrics
- Accelerate common analytical queries by avoiding repeated aggregations

Optimization benefits:
- Reduce CPU and I/O for frequently executed dashboards
- Maintain aggregates incrementally or periodically to keep freshness

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L206)

### Concurrency Control and Locking Strategies
- Demonstrates SELECT ... FOR UPDATE and SELECT ... FOR SHARE for consistency
- Shows optimistic locking with version columns and stored procedures
- Provides deadlock prevention via consistent lock ordering and timeouts

Optimization impact:
- Proper locking reduces contention and improves throughput under concurrent loads
- SELECT ... FOR UPDATE should be scoped to minimal sets to minimize lock duration

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L28)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L37-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)

### Transaction Examples and Query Patterns
- Transactions demonstrate atomic updates across related entities
- Procedures show consistent patterns for inserts and updates, aiding query predictability

Optimization implications:
- Short transactions reduce lock contention
- Batch operations can reduce overhead for bulk updates

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L98)

### ER Diagram and Referential Integrity
- ER diagram illustrates relationships among OLTP entities
- Foreign keys enforce referential integrity and guide join optimization

Optimization guidance:
- Ensure foreign key constraints are present to enable efficient join planning
- Use covering indexes on foreign keys and frequently filtered columns

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)

### Normalization Analysis and Denormalization Trade-offs
- OLTP schema is normalized to 3NF
- Some denormalization in fact tables (summary counts) is intentional for query performance

Optimization considerations:
- Understand trade-offs between storage, maintenance, and query performance
- Normalize dimensions to reduce redundancy and improve update efficiency

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)

## Dependency Analysis
```mermaid
graph LR
A["Accident"] --> F["FactAccident"]
L["Location"] --> FL["DimLocation"]
W["Weather"] --> FW["DimWeather"]
F --> FD["DimDate"]
F --> FT["DimTime"]
F --> FL
F --> FW
F --> FAT["DimAccidentType"]
F --> BAV["BridgeAccidentVehicle"]
F --> BAP["BridgeAccidentPerson"]
F --> AM["AggAccidentMonthly"]
F --> AD["AggAccidentDaily"]
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L102)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)

## Performance Considerations
- Indexes on FactAccident foreign keys improve join performance
- Aggregate tables accelerate time-series analytics
- Proper use of EXPLAIN helps identify bottlenecks and missing indexes
- Cost-based optimization favors equi-joins on indexed keys

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and remedies:
- Slow joins: Verify indexes on foreign keys and join columns; use EXPLAIN to confirm index usage
- Contention under concurrency: Apply appropriate isolation levels, use SELECT ... FOR SHARE where safe, and adopt optimistic locking for low-conflict scenarios
- Deadlocks: Follow consistent lock ordering and set reasonable lock wait timeouts
- Inefficient ETL: Ensure dimension tables are populated first; apply filters early; consider staging and batching

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

## Conclusion
The Road Accident Analysis System leverages a well-designed star schema with indexes, bridge tables, and aggregate tables to optimize analytical query performance. By applying join optimization strategies, eliminating subqueries where possible, and utilizing EXPLAIN for performance analysis, the system achieves scalable and efficient reporting. Proper concurrency control and transaction design further enhance reliability under load.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Query Optimization Techniques and Examples

- Query Execution Plan Analysis
  - Use EXPLAIN to analyze query plans and identify missing indexes or inefficient joins
  - Focus on reducing table scans and unnecessary sorts

- Join Optimization Strategies
  - Favor equi-joins on surrogate keys
  - Filter early using WHERE clauses on dimension attributes
  - Use aggregate tables for time-based rollups

- Subquery Elimination Techniques
  - Replace correlated subqueries with JOINs where possible
  - Precompute counts and metrics in aggregate tables

- Index Utilization Strategies
  - Ensure indexes exist on foreign keys and frequently filtered columns
  - Consider composite indexes for multi-column filters

- Cost-Based Optimization Approaches
  - Leverage equi-joins and indexed keys
  - Use aggregate tables to reduce computational overhead

- Examples of Optimized Analytical Queries
  - Trends by month: Join FactAccident with DimDate and group by year/month
  - Accidents by weather condition: Join FactAccident with DimWeather and group by weather category
  - Hotspot analysis by location: Join FactAccident with DimLocation and group by city/road
  - Time-based analysis: Join FactAccident with DimTime and group by time_of_day

[No sources needed since this section provides general guidance]