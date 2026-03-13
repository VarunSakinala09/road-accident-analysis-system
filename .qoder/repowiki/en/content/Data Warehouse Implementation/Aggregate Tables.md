# Aggregate Tables

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://database/schema/01_create_database.sql)
- [sample_data.sql](file://scripts/sample_data.sql)
- [er_diagram.mmd](file://docs/er-diagrams/er_diagram.mmd)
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
This document explains the aggregate tables designed for performance optimization in the data warehouse: AggAccidentMonthly and AggAccidentDaily. It describes their summarized structures, primary keys, and aggregated measure calculations, and outlines the rationale for pre-aggregation to improve query performance on large datasets. It also covers aggregation strategies, refresh mechanisms, maintenance procedures, usage examples in analytical queries, comparisons with detailed fact table queries, guidelines for choosing aggregation levels, and the trade-offs between storage space and query performance.

## Project Structure
The aggregate tables are part of the data warehouse star schema design. They sit alongside dimension tables and the fact table, enabling fast roll-ups and trend analysis without scanning large volumes of detailed facts.

```mermaid
graph TB
subgraph "Data Warehouse"
F["FactAccident"]
D1["DimDate"]
D2["DimLocation"]
D3["DimWeather"]
D4["DimAccidentType"]
M["AggAccidentMonthly"]
D["AggAccidentDaily"]
end
F --> D1
F --> D2
F --> D3
F --> D4
M --- F
D --- F
```

**Diagram sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L206)

**Section sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L206)

## Core Components
This section documents the two aggregate tables and their roles in the data warehouse.

- AggAccidentMonthly
  - Purpose: Pre-computed monthly summaries of accidents by calendar month, location, and accident type.
  - Primary Key: Composite key combining year_month, location_key, and accident_type_key.
  - Measures:
    - total_accidents
    - total_injured
    - total_fatalities
    - total_damage
    - avg_response_time

- AggAccidentDaily
  - Purpose: Pre-computed daily summaries of accidents by date and location.
  - Primary Key: Composite key combining date_key and location_key.
  - Measures:
    - accident_count
    - injured_count
    - fatality_count
    - vehicle_count

These aggregates enable efficient reporting on time-series trends and hotspot analysis without scanning the entire FactAccident table.

**Section sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L206)

## Architecture Overview
The aggregate tables complement the dimensional model by storing pre-aggregated metrics. They are refreshed via ETL procedures that compute aggregations from the detailed FactAccident and related dimension tables.

```mermaid
sequenceDiagram
participant OLTP as "OLTP Source Tables"
participant ETL as "ETL Procedure"
participant DW as "Data Warehouse"
participant AGG as "Aggregate Tables"
OLTP-->>ETL : "New or changed rows"
ETL->>DW : "Load FactAccident"
ETL->>AGG : "Compute and write monthly/daily aggregates"
AGG-->>DW : "Pre-aggregated summary rows"
```

**Diagram sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L288-L318)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L206)

## Detailed Component Analysis

### AggAccidentMonthly
- Structure
  - Dimensions: year_month, location_key, accident_type_key
  - Measures: total_accidents, total_injured, total_fatalities, total_damage, avg_response_time
- Primary Key: (year_month, location_key, accident_type_key)
- Typical Usage
  - Trend analysis by month and location
  - Comparative analysis across accident types
- Refresh Strategy
  - Recompute per unique combination of year_month, location_key, and accident_type_key
  - Summarize counts and totals from FactAccident filtered by the target period
- Maintenance
  - Truncate or delete outdated partitions/months prior to recomputation
  - Rebuild indexes after bulk loads if necessary

```mermaid
flowchart TD
Start(["Start Monthly Aggregation"]) --> Filter["Filter FactAccident by period"]
Filter --> Group["Group by year_month, location_key, accident_type_key"]
Group --> Compute["Compute totals and averages"]
Compute --> Upsert["Upsert into AggAccidentMonthly"]
Upsert --> End(["End"])
```

**Diagram sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L193)

**Section sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L193)

### AggAccidentDaily
- Structure
  - Dimensions: date_key, location_key
  - Measures: accident_count, injured_count, fatality_count, vehicle_count
- Primary Key: (date_key, location_key)
- Typical Usage
  - Daily hotspots and incident counts
  - Short-term trend monitoring
- Refresh Strategy
  - Recompute per unique combination of date_key and location_key
  - Summarize counts and totals from FactAccident filtered by the target date(s)
- Maintenance
  - Manage partition boundaries aligned with DimDate
  - Purge stale daily aggregates as needed

```mermaid
flowchart TD
Start2(["Start Daily Aggregation"]) --> Filter2["Filter FactAccident by date range"]
Filter2 --> Group2["Group by date_key, location_key"]
Group2 --> Compute2["Compute counts and totals"]
Compute2 --> Upsert2["Upsert into AggAccidentDaily"]
Upsert2 --> End2(["End"])
```

**Diagram sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L195-L206)

**Section sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L195-L206)

### FactAccident and Dimension Tables
- FactAccident holds foreign keys to DimDate, DimLocation, DimWeather, and DimAccidentType, plus measures such as response_time_minutes, estimated_damage, and counts for injuries and fatalities.
- DimDate provides hierarchical date attributes (year_month, full_date, day_of_week, etc.) used for time-based grouping.
- DimLocation provides geographic hierarchy and derived attributes used for hotspot analysis.
- DimAccidentType classifies accidents by severity, collision type, road/light conditions, and alcohol involvement.

```mermaid
erDiagram
FACTACCIDENT {
int accident_key PK
int date_key FK
int time_key FK
int location_key FK
int weather_key FK
int accident_type_key FK
varchar report_no
int response_time_minutes
decimal estimated_damage
int num_vehicles_involved
int num_persons_involved
int num_injured
int num_fatalities
}
DIMDATE {
int date_key PK
date full_date
int year_number
int month_number
int day_of_month
}
DIMLOCATION {
int location_key PK
int location_id
string city
string state
string region
}
DIMACCIDENTTYPE {
int accident_type_key PK
string severity
string collision_type
string road_condition
string light_condition
boolean alcohol_involved
}
FACTACCIDENT }o--|| DIMDATE : "has"
FACTACCIDENT }o--|| DIMLOCATION : "has"
FACTACCIDENT }o--|| DIMACCIDENTTYPE : "classified_by"
```

**Diagram sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L16-L110)

**Section sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L16-L110)

## Dependency Analysis
- Aggregates depend on FactAccident and dimension tables for accurate grouping and measure computation.
- AggAccidentMonthly depends on DimDate.year_number and DimDate.month_number to form year_month, and on DimLocation and DimAccidentType for spatial and classification groupings.
- AggAccidentDaily depends on DimDate.date_key and DimLocation for daily roll-ups.

```mermaid
graph LR
FA["FactAccident"] --> MD["AggAccidentMonthly"]
FA --> AD["AggAccidentDaily"]
DD["DimDate"] --> MD
DL["DimLocation"] --> MD
DAT["DimAccidentType"] --> MD
DD --> AD
DL --> AD
```

**Diagram sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L206)

**Section sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L206)

## Performance Considerations
- Why pre-aggregation helps
  - Reduces I/O by avoiding scans of millions of rows in FactAccident for common roll-ups.
  - Improves query response time for dashboards and reports that repeatedly access the same time/location slices.
- Storage vs. performance trade-offs
  - Aggregates increase storage footprint but dramatically reduce CPU and I/O during analytical queries.
  - Choose granularity carefully: daily and monthly aggregates cover most reporting needs while keeping storage manageable.
- Indexing and partitioning
  - Maintain indexes on date_key and location_key to accelerate daily aggregation.
  - Consider partitioning aggregates by time periods (e.g., monthly) to simplify refresh and purging.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Symptoms of stale aggregates
  - Reports show outdated counts or missing recent data.
  - Discrepancies between aggregate totals and fresh queries against FactAccident.
- Remediation steps
  - Verify ETL runs and timestamps; ensure the load procedure completes successfully.
  - Recompute affected periods (monthly or daily) by filtering FactAccident to the impacted date ranges.
  - Confirm dimension keys (date_key, location_key, accident_type_key) match between FactAccident and aggregates.
- Validation
  - Compare row counts and totals from AggAccidentMonthly/AggAccidentDaily with equivalent queries on FactAccident grouped by the same keys.

**Section sources**
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L288-L318)
- [star_schema_design.sql](file://data-warehouse/star_schema_design.sql#L180-L206)

## Conclusion
AggAccidentMonthly and AggAccidentDaily provide essential performance optimizations for analytical workloads by pre-computing frequently accessed roll-ups. Their design leverages the dimensional model to deliver fast insights on trends, hotspots, and severity patterns. Proper refresh strategies, maintenance routines, and careful selection of aggregation levels balance storage costs with query performance gains.