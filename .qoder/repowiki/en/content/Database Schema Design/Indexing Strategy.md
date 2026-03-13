# Indexing Strategy

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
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
This document details the database indexing strategy implemented in the Road Accident Analysis System. It covers single-column and composite indexes across operational and data warehouse schemas, explains the rationale for each index based on query patterns and performance goals, and documents maintenance implications, storage overhead, and write operation impacts. It also provides recommendations for usage and performance monitoring.

## Project Structure
The indexing strategy spans two complementary environments:
- Operational OLTP schema: Defines primary and foreign keys plus indexes on frequently filtered and joined columns.
- Data Warehouse star schema: Adds indexes on fact table foreign keys to accelerate joins and aggregations.

```mermaid
graph TB
subgraph "Operational OLTP"
ACC["Accident"]
LOC["Location"]
WEATHER["Weather"]
VEHICLE["Vehicle"]
PERSON["Person"]
end
subgraph "Data Warehouse"
FACT["FactAccident"]
DATEDIM["DimDate"]
TIMEDIM["DimTime"]
LOC_DIM["DimLocation"]
WEATHDIM["DimWeather"]
TYPE_DIM["DimAccidentType"]
end
ACC --> LOC
ACC --> WEATHER
VEHICLE --> ACC
PERSON --> ACC
FACT --> DATEDIM
FACT --> TIMEDIM
FACT --> LOC_DIM
FACT --> WEATHDIM
FACT --> TYPE_DIM
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
This section catalogs all indexes and their roles in query acceleration and transaction processing.

- Operational OLTP indexes
  - Location: composite index on latitude and longitude; single-column indexes on city and state.
  - Weather: single-column index on observed_at; composite index on latitude and longitude.
  - Accident: single-column index on occurred_at; single-column index on severity; single-column index on location_id; single-column index on weather_id.
  - Vehicle: single-column index on accident_id; single-column index on vehicle_type.
  - Person: single-column index on accident_id; single-column index on role.
  - Unique constraint on report_no to enforce uniqueness and improve lookup performance.

- Data Warehouse indexes
  - FactAccident: indexes on date_key, location_key, weather_key, and accident_type_key to optimize joins and aggregations.

These indexes are designed to support:
- Transaction processing workflows (inserts, updates, deletes) with minimal write overhead.
- Analytical queries (aggregations, groupings, joins) commonly executed in dashboards and reports.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L102)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L24-L26)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L43-L44)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L67-L71)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L84-L86)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L99-L101)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L220)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)

## Architecture Overview
The indexing strategy aligns with the system’s dual-mode architecture:
- OLTP indexes optimize transactional inserts and updates, ensuring fast lookups for foreign keys and frequently filtered columns.
- DW indexes accelerate star-schema joins and aggregations typical of analytical reporting.

```mermaid
graph TB
ACC["Accident<br/>Indexes: occurred_at, severity, location_id, weather_id"]
LOC["Location<br/>Indexes: coords(lat,lon), city, state"]
WEATH["Weather<br/>Indexes: observed_at, coords(lat,lon)"]
FACT["FactAccident<br/>DW Indexes: date_key, location_key, weather_key, accident_type_key"]
ACC --> LOC
ACC --> WEATH
FACT --> LOC
FACT --> WEATH
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L27)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L33-L45)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)

## Detailed Component Analysis

### Location Indexes
- Composite index on latitude and longitude: Supports spatial proximity queries and joins on location coordinates.
- Single-column index on city: Accelerates filtering by city.
- Single-column index on state: Accelerates filtering by state.

Rationale:
- Spatial analytics often filter by bounding boxes or nearest-neighbor searches; the coordinate composite index enables efficient range scans.
- City/state filters are common in regional dashboards and administrative reporting.

Maintenance and overhead:
- Storage overhead proportional to the number of rows multiplied by the index key size.
- Write cost increases on INSERT/UPDATE/DELETE due to maintaining index entries.

Usage examples:
- Filtering by city or state for regional summaries.
- Joining with FactAccident on location_key for hotspot analysis.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L27)

### Weather Indexes
- Single-column index on observed_at: Optimizes time-series queries and ETL window filtering.
- Composite index on latitude and longitude: Supports spatial joins and weather lookups by coordinates.

Rationale:
- ETL procedures filter recent records by observed_at; the index reduces scan time.
- Spatial joins with accidents and locations benefit from the coordinate composite index.

Maintenance and overhead:
- Additional disk footprint and write amplification on updates.

Usage examples:
- Time-bound weather trend analysis.
- Joining with FactAccident for weather-condition-based insights.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L33-L45)

### Accident Indexes
- Single-column index on occurred_at: Essential for time-range filtering and chronological dashboards.
- Single-column index on severity: Supports severity-based analytics and filtering.
- Single-column index on location_id: Accelerates joins to Location and downstream aggregations.
- Single-column index on weather_id: Accelerates joins to Weather and weather-condition analytics.

Rationale:
- Transaction processing inserts new accidents with occurred_at timestamps; the index speeds up ETL and recent-data queries.
- Severity filtering is common in risk analysis and executive dashboards.
- Foreign key joins to Location and Weather are frequent in analytical queries.

Maintenance and overhead:
- Write cost increases on inserts/updates/deletes due to index maintenance.

Usage examples:
- Trend analysis by occurred_at.
- Severity distribution and counts.
- Join with DimLocation and DimWeather in the data warehouse.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L51-L72)

### Vehicle and Person Indexes
- Vehicle: index on accident_id to speed joins and counts; index on vehicle_type for categorical filtering.
- Person: index on accident_id to speed joins and counts; index on role for categorical filtering.

Rationale:
- Many analytical queries aggregate vehicles and persons per accident; these indexes reduce join costs.
- Role and vehicle_type filters are common in demographic and vehicle-type analyses.

Maintenance and overhead:
- Index maintenance overhead on inserts/deletes in Vehicle and Person.

Usage examples:
- Counting vehicles and persons per accident.
- Filtering by role or vehicle type for targeted reports.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L78-L102)

### Data Warehouse FactAccident Indexes
- Index on date_key: Accelerates joins to DimDate and time-based aggregations.
- Index on location_key: Accelerates joins to DimLocation and spatial aggregations.
- Index on weather_key: Accelerates joins to DimWeather and weather-condition aggregations.
- Index on accident_type_key: Accelerates joins to DimAccidentType and severity/collision-type aggregations.

Rationale:
- FactAccident is the central table for analytics; foreign key indexes are essential for star-schema performance.
- Aggregations by date, location, weather, and type are frequent in dashboards.

Maintenance and overhead:
- Significant write cost due to high cardinality foreign keys and large row counts.
- Consider periodic maintenance windows for rebuilding if fragmentation occurs.

Usage examples:
- Monthly summaries by location and type.
- Daily counts by date and location.
- Weather-condition impact analysis.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L215)

### Unique Constraint on Report Number
- Unique index on report_no: Ensures uniqueness and accelerates lookups by report number.

Rationale:
- Report numbers are unique identifiers used in transaction processing and reporting.
- Unique constraints prevent duplicates and improve lookup performance.

Maintenance and overhead:
- Slight write cost for uniqueness checks on inserts/updates.

Usage examples:
- Lookup and validation of report numbers in transaction procedures.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L219-L220)

## Dependency Analysis
The indexing strategy depends on:
- Foreign key relationships to ensure referential integrity and meaningful joins.
- Transaction procedures that insert/update/delete data, driving index write costs.
- Analytical queries that rely on indexes for join and aggregation performance.

```mermaid
graph TB
ACC["Accident"]
LOC["Location"]
WEATH["Weather"]
VEHICLE["Vehicle"]
PERSON["Person"]
FACT["FactAccident"]
ACC --> LOC
ACC --> WEATH
VEHICLE --> ACC
PERSON --> ACC
FACT --> LOC
FACT --> WEATH
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L145-L149)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L108-L126)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)

## Performance Considerations
- Index selection rationale
  - Single-column indexes on frequently filtered columns (occurred_at, severity, location_id, weather_id, report_no) minimize scan costs for transactional and analytical queries.
  - Composite indexes on spatial coordinates (Location.latitude+longitude, Weather.latitude+longitude) enable efficient spatial joins and range queries.
  - DW fact table foreign key indexes are critical for star-schema join performance.

- Write operation impact
  - Each INSERT/UPDATE/DELETE incurs index maintenance overhead proportional to the number of indexes on the table.
  - OLTP indexes on high-volume tables (Accident, Vehicle, Person) increase write latency; DW indexes on FactAccident similarly increase write costs.

- Storage overhead
  - Indexes require additional disk space; overhead scales with row count and key size.
  - Consider partitioning or archiving historical data to manage index size growth.

- Maintenance recommendations
  - Periodically analyze index selectivity and unused indexes; remove or rebuild as needed.
  - Monitor query plans to ensure indexes are used effectively.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
Common issues and resolutions:
- Slow analytical queries
  - Verify that joins use indexed foreign keys and that appropriate indexes exist on dimension tables.
  - Use EXPLAIN to confirm index usage and consider adding missing indexes.

- High write latency
  - Review transaction procedures for bulk operations; consider batching and minimizing unnecessary updates.
  - Evaluate whether DW indexes are causing excessive write overhead during ETL; consider maintenance windows.

- Lock contention
  - Ensure unique indexes (e.g., report_no) are present to reduce gap locking and improve concurrency.
  - Apply consistent locking order in multi-table updates to prevent deadlocks.

- Monitoring lock waits
  - Use provided monitoring queries to inspect current locks and waiting transactions.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L215-L220)

## Conclusion
The indexing strategy balances transactional efficiency and analytical performance across the Road Accident Analysis System. Operational OLTP indexes target high-frequency filters and joins, while DW indexes accelerate star-schema aggregations. Careful consideration of write overhead, storage, and maintenance is essential for sustained performance. Regular monitoring and periodic tuning will ensure indexes continue to serve query patterns effectively.