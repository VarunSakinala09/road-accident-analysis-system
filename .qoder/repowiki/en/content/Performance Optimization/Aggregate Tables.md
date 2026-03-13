# Aggregate Tables

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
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
This document explains the aggregate table implementation designed for analytical query performance in the data warehouse. It focuses on two aggregate tables:
- AggAccidentMonthly: monthly rollup by date and geographic/accident-type dimensions
- AggAccidentDaily: daily rollup by date and geographic dimension

It documents the aggregation functions used during ETL, the partitioning strategy by date ranges and geographic hierarchies, maintenance procedures to keep aggregates current, refresh schedules, and data consistency mechanisms. It also demonstrates how these aggregates reduce query execution time for common analytical scenarios and outlines the trade-offs between storage space and query performance.

## Project Structure
The aggregate tables are part of the data warehouse star schema design. Supporting components include:
- Dimension tables (date/time/location/weather/vehicle/person/accident type)
- Fact table (FactAccident)
- ETL procedures for loading and maintaining aggregates
- OLTP schema and sample data for testing
- Concurrency control and transaction examples

```mermaid
graph TB
subgraph "Data Warehouse"
D1["DimDate"]
D2["DimTime"]
D3["DimLocation"]
D4["DimWeather"]
D5["DimVehicle"]
D6["DimPerson"]
D7["DimAccidentType"]
F["FactAccident"]
AM["AggAccidentMonthly"]
AD["AggAccidentDaily"]
end
subgraph "OLTP"
O1["Location"]
O2["Weather"]
O3["Accident"]
O4["Vehicle"]
O5["Person"]
end
O3 --> F
O1 --> F
O2 --> F
O4 --> F
O5 --> F
D1 --> F
D2 --> F
D3 --> F
D4 --> F
D5 --> F
D6 --> F
D7 --> F
F --> AM
F --> AD
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L150)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)

## Core Components
- AggAccidentMonthly: stores monthly summaries keyed by year_month, location_key, and accident_type_key. Measures include counts and totals for accidents, injuries, fatalities, and damage, plus average response time.
- AggAccidentDaily: stores daily summaries keyed by date_key and location_key. Measures include counts for accidents, injuries, fatalities, and vehicles.

These tables are populated by ETL procedures that summarize FactAccident and related bridge tables.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L206)

## Architecture Overview
The aggregate tables are designed to accelerate analytical queries by precomputing aggregations. The ETL process loads FactAccident from OLTP and then computes monthly and daily aggregates. Indexes on FactAccident support efficient grouping and joins.

```mermaid
sequenceDiagram
participant OLTP as "OLTP DB"
participant ETL as "ETL Procedure"
participant DW as "Data Warehouse"
participant AGG as "Aggregates"
OLTP->>ETL : Source data (Accident/Vehicle/Person)
ETL->>DW : Load FactAccident
DW-->>ETL : FactAccident rows
ETL->>AGG : Compute AggAccidentMonthly
ETL->>AGG : Compute AggAccidentDaily
AGG-->>DW : Updated aggregates
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

## Detailed Component Analysis

### AggAccidentMonthly
Purpose:
- Provide monthly rollups for trend analysis across locations and accident types.
- Reduce scanning of FactAccident for monthly summaries.

Key design elements:
- Composite primary key: year_month, location_key, accident_type_key
- Measures: total_accidents, total_injured, total_fatalities, total_damage, avg_response_time
- Partitioning strategy: by date ranges (year_month) and geographic hierarchies (location_key), plus accident type (accident_type_key)

Aggregation functions used during ETL:
- COUNT(total_accidents): counts of accidents per month/location/type
- SUM(total_injured, total_fatalities, total_damage): totals for injuries, fatalities, and economic impact
- AVG(avg_response_time): average response time per month/location/type

Partitioning by date ranges:
- year_month serves as the leading key for monthly partitioning, enabling targeted refreshes and pruning of old partitions.

Geographic hierarchies:
- location_key enables drill-down by city/district/state/region, allowing hotspot and regional analyses.

Maintenance and refresh:
- Refresh schedule: monthly or incremental by latest year_month
- Data consistency: ensure FactAccident is fully loaded before computing aggregates; use transactions and appropriate isolation levels to avoid dirty reads.

Trade-offs:
- Storage overhead for precomputed summaries
- Faster analytical queries at the cost of ETL compute and storage

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L193)

### AggAccidentDaily
Purpose:
- Provide daily rollups for operational dashboards and near-real-time monitoring.
- Reduce scanning of FactAccident for daily summaries.

Key design elements:
- Composite primary key: date_key, location_key
- Measures: accident_count, injured_count, fatality_count, vehicle_count

Aggregation functions used during ETL:
- COUNT(accident_count): counts of accidents per day/location
- SUM(injured_count, fatality_count): totals for injuries and fatalities
- SUM(vehicle_count): total vehicles involved per day/location

Partitioning by date ranges:
- date_key enables daily partitioning and efficient pruning of older partitions.

Geographic hierarchies:
- location_key enables local-level reporting and hotspots.

Maintenance and refresh:
- Refresh schedule: daily or incremental by latest date_key
- Data consistency: ensure FactAccident is fully loaded before computing aggregates; use concurrency controls to avoid conflicts.

Trade-offs:
- Additional storage for daily summaries
- Substantially faster daily analytics compared to scanning FactAccident

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L195-L206)

### ETL and Aggregation Functions
ETL procedures:
- LoadFactAccidents: loads FactAccident from OLTP tables and populates degenerate dimensions and measures.
- Aggregation procedures: compute AggAccidentMonthly and AggAccidentDaily from FactAccident and bridge tables.

Aggregation functions:
- COUNT: used to count accidents, vehicles, and persons
- SUM: used to sum injuries, fatalities, and economic damage
- AVG: used to compute average response time

Partitioning strategy:
- Monthly partitioning via year_month for AggAccidentMonthly
- Daily partitioning via date_key for AggAccidentDaily
- Geographic partitioning via location_key for both tables

Maintenance procedures:
- Refresh aggregates after FactAccident is populated
- Use transactions and concurrency controls to maintain consistency
- Monitor for deadlocks and handle appropriately

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

### Data Model Relationships
The aggregate tables depend on dimension keys present in FactAccident. The star schema supports efficient joins and aggregations.

```mermaid
erDiagram
ACCIDENT {
int accident_id PK
datetime occurred_at
int location_id FK
int severity
int weather_id FK
int response_time_minutes
decimal estimated_damage
int num_vehicles
int num_injured
int num_fatalities
}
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
decimal temp_c
decimal precipitation_mm
}
FACTACCIDENT {
int accident_key PK
int date_key FK
int time_key FK
int location_key FK
int weather_key FK
int accident_type_key FK
int response_time_minutes
decimal estimated_damage
int num_vehicles_involved
int num_persons_involved
int num_injured
int num_fatalities
}
AGGACCIDENTMONTHLY {
int year_month
int location_key FK
int accident_type_key FK
int total_accidents
int total_injured
int total_fatalities
decimal total_damage
decimal avg_response_time
}
AGGACCIDENTDAILY {
int date_key FK
int location_key FK
int accident_count
int injured_count
int fatality_count
int vehicle_count
}
ACCIDENT ||--o{ FACTACCIDENT : "generates"
LOCATION ||--o{ FACTACCIDENT : "located_at"
WEATHER ||--o{ FACTACCIDENT : "conditions_during"
FACTACCIDENT ||--o{ AGGACCIDENTMONTHLY : "aggregated_by"
FACTACCIDENT ||--o{ AGGACCIDENTDAILY : "aggregated_by"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L114-L206)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L102)

## Dependency Analysis
- AggAccidentMonthly depends on:
  - FactAccident measures and foreign keys (date_key, location_key, accident_type_key)
  - DimDate for year_month conversion
  - DimAccidentType for classification
- AggAccidentDaily depends on:
  - FactAccident measures and foreign keys (date_key, location_key)
  - DimDate for date_key resolution

```mermaid
graph LR
F["FactAccident"] --> AM["AggAccidentMonthly"]
F --> AD["AggAccidentDaily"]
D1["DimDate"] --> AM
D7["DimAccidentType"] --> AM
D1 --> AD
D3["DimLocation"] --> AM
D3 --> AD
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L114-L206)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L114-L206)

## Performance Considerations
- Query acceleration:
  - Aggregates eliminate repeated scans and GROUP BY operations on FactAccident for monthly and daily summaries.
  - Indexes on FactAccident date_key and location_key improve join and filtering performance.
- Storage vs. compute trade-offs:
  - Aggregates require additional disk space but dramatically reduce CPU and I/O for analytical queries.
- Partitioning benefits:
  - Monthly/year_month partitioning reduces I/O by pruning irrelevant partitions.
  - Daily date_key partitioning enables fast incremental refreshes.
- ETL efficiency:
  - Pre-aggregation reduces runtime for dashboard queries and ad-hoc analytics.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and remedies:
- Inconsistent aggregates after ETL:
  - Verify FactAccident population and ensure ETL runs to completion before computing aggregates.
  - Use transactions to maintain atomicity during aggregation updates.
- Concurrency and deadlocks:
  - Apply consistent locking order and appropriate isolation levels.
  - Use optimistic locking where suitable to minimize contention.
- Performance regressions:
  - Confirm indexes exist on FactAccident and dimension keys.
  - Monitor lock waits and adjust timeouts as needed.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
AggAccidentMonthly and AggAccidentDaily are essential for analytical performance in the data warehouse. They precompute frequently accessed summaries, enabling fast trend analysis and operational reporting. Proper ETL, partitioning, and maintenance procedures ensure data freshness and reliability. While storage overhead is introduced, the significant reduction in query execution time makes these aggregates a worthwhile investment for analytical workloads.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Example Analytical Scenarios and Expected Performance Gains
- Monthly trend analysis by location and accident type:
  - Without aggregates: requires scanning FactAccident and performing GROUP BY on date_key, location_key, and accident_type_key.
  - With AggAccidentMonthly: direct read of precomputed rows by year_month, location_key, and accident_type_key.
- Daily operational monitoring:
  - Without aggregates: scanning FactAccident filtered by date_key and grouped by location_key.
  - With AggAccidentDaily: direct read of precomputed rows by date_key and location_key.

[No sources needed since this section provides general guidance]

### Maintenance and Refresh Schedules
- Daily:
  - Refresh AggAccidentDaily for the previous day’s date_key.
- Monthly:
  - Refresh AggAccidentMonthly for the previous month’s year_month.
- Incremental vs. full refresh:
  - Prefer incremental refreshes by latest partitions to minimize ETL duration.
- Validation:
  - Compare row counts and measure sums between FactAccident and aggregates after refresh.

[No sources needed since this section provides general guidance]