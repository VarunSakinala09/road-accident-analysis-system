# Dimension Tables

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
This document provides comprehensive documentation for the dimension tables in the Road Accident Analysis System data warehouse. It covers the design rationale, structure, primary and foreign keys, data types, dimensional modeling approach, and how each dimension supports analytical queries. It also includes examples of dimension table creation, data population procedures, lookup patterns, maintenance practices, data quality checks, and performance considerations for large dimensional datasets.

## Project Structure
The dimension tables are part of a star schema design that separates dimensional entities from the fact table. The star schema design script defines the dimension tables, the fact table, bridge tables for many-to-many relationships, aggregate tables for performance, and indexes. Supporting scripts define the operational data store (ODS) tables and sample data for verification.

```mermaid
graph TB
subgraph "Operational Layer (ODS)"
ODS_Accident["Accident"]
ODS_Location["Location"]
ODS_Weather["Weather"]
ODS_Vehicle["Vehicle"]
ODS_Person["Person"]
end
subgraph "Data Warehouse (Star Schema)"
DW_DimDate["DimDate"]
DW_DimTime["DimTime"]
DW_DimLocation["DimLocation"]
DW_DimWeather["DimWeather"]
DW_DimVehicle["DimVehicle"]
DW_DimPerson["DimPerson"]
DW_DimAccidentType["DimAccidentType"]
DW_FactAccident["FactAccident"]
DW_BridgeAV["BridgeAccidentVehicle"]
DW_BridgeAP["BridgeAccidentPerson"]
DW_AggMonthly["AggAccidentMonthly"]
DW_AggDaily["AggAccidentDaily"]
end
ODS_Accident --> DW_FactAccident
ODS_Location --> DW_DimLocation
ODS_Weather --> DW_DimWeather
ODS_Vehicle --> DW_DimVehicle
ODS_Person --> DW_DimPerson
DW_DimDate --> DW_FactAccident
DW_DimTime --> DW_FactAccident
DW_DimAccidentType --> DW_FactAccident
DW_FactAccident --> DW_BridgeAV
DW_FactAccident --> DW_BridgeAP
DW_FactAccident --> DW_AggMonthly
DW_FactAccident --> DW_AggDaily
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L110)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L156-L174)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L206)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
This section documents each dimension table in the star schema, including structure, primary keys, foreign key relationships, data types, and business rule derivations.

- DimDate
  - Purpose: Calendar and date-related attributes for time-based analytics.
  - Primary key: date_key (integer, YYYYMMDD).
  - Attributes: full_date, day_of_week, day_name, day_of_month, day_of_year, week_of_year, month_number, month_name, quarter, year_number, fiscal_quarter, is_weekend, is_holiday, holiday_name.
  - Business rules: date_key derived from full_date; weekend flag based on day of week; fiscal quarter derived from calendar quarter.
  - Typical use: Join with FactAccident on date_key for time-series reporting.

- DimTime
  - Purpose: Time-of-day attributes for temporal analysis.
  - Primary key: time_key (integer, HHMMSS).
  - Attributes: full_time, hour, minute, second, am_pm, time_of_day (Morning, Afternoon, Evening, Night), is_rush_hour.
  - Business rules: time_of_day segmented by hour ranges; rush hour defined by specific hours.
  - Typical use: Join with FactAccident on time_key for time-of-day trends.

- DimLocation
  - Purpose: Geographic and administrative location attributes.
  - Primary key: location_key (auto-increment surrogate).
  - Natural key: location_id (reference to ODS).
  - Attributes: latitude, longitude, wkt, road_name, city, district, state, postal_code, region (derived), traffic_density_rating (derived), effective_date, expiration_date, is_current.
  - Business rules: region and traffic density derived from geography; is_current indicates latest version for slowly changing dimensions (SCD Type 2-like).
  - Typical use: Join with FactAccident on location_key for spatial analytics.

- DimWeather
  - Purpose: Weather conditions at the time of the incident.
  - Primary key: weather_key (auto-increment surrogate).
  - Natural key: weather_id (reference to ODS).
  - Attributes: temp_range (derived), precipitation_level (derived), visibility_level (derived), wind_level (derived), weather_category (derived), weather_desc.
  - Business rules: categories derived from thresholds of measured values.
  - Typical use: Join with FactAccident on weather_key for weather impact analysis.

- DimVehicle
  - Purpose: Vehicle characteristics for vehicle-centric analysis.
  - Primary key: vehicle_key (auto-increment surrogate).
  - Natural key: vehicle_id (reference to ODS).
  - Attributes: vehicle_type, vehicle_make, vehicle_model, vehicle_year, vehicle_age_category (derived), vehicle_category (derived).
  - Business rules: derived categories based on vehicle_year and type.
  - Typical use: BridgeAccidentVehicle links to FactAccident for multi-vehicle incidents.

- DimPerson
  - Purpose: Individual characteristics for person-centric analysis.
  - Primary key: person_key (auto-increment surrogate).
  - Natural key: person_id (reference to ODS).
  - Attributes: role, age, age_group (derived), sex, injury_severity.
  - Business rules: age_group derived from age ranges.
  - Typical use: BridgeAccidentPerson links to FactAccident for multi-person incidents.

- DimAccidentType
  - Purpose: Classification of accident types for categorical analysis.
  - Primary key: accident_type_key (auto-increment surrogate).
  - Attributes: severity, collision_type, road_condition, light_condition, alcohol_involved, accident_category (derived).
  - Business rules: derived category based on severity and other attributes.
  - Typical use: Join with FactAccident for severity and type analysis.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L110)

## Architecture Overview
The star schema architecture separates dimensional entities from the fact table. The fact table FactAccident holds measures and foreign keys to dimension tables. Bridge tables handle many-to-many relationships between accidents and vehicles/persons. Aggregate tables precompute summaries for performance.

```mermaid
erDiagram
DimDate ||--|| FactAccident : "date_key"
DimTime ||--|| FactAccident : "time_key"
DimLocation ||--|| FactAccident : "location_key"
DimWeather ||--|| FactAccident : "weather_key"
DimAccidentType ||--|| FactAccident : "accident_type_key"
FactAccident }o--o{ DimVehicle : "BridgeAccidentVehicle"
FactAccident }o--o{ DimPerson : "BridgeAccidentPerson"
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L156-L174)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L174)

## Detailed Component Analysis

### DimDate
- Structure and primary key: date_key (YYYYMMDD integer).
- Data types: integer for keys, date/time for temporal fields, small integers/tiny integers for numeric attributes, boolean for flags.
- Business rule derivations:
  - Weekend flag based on day of week.
  - Fiscal quarter derived from calendar quarter.
- Typical analytical queries: monthly trends, weekday vs weekend comparisons, seasonality analysis.

```mermaid
classDiagram
class DimDate {
+int date_key
+date full_date
+tinyint day_of_week
+varchar day_name
+tinyint day_of_month
+smallint day_of_year
+tinyint week_of_year
+tinyint month_number
+varchar month_name
+tinyint quarter
+smallint year_number
+tinyint fiscal_quarter
+boolean is_weekend
+boolean is_holiday
+varchar holiday_name
}
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L32)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L32)

### DimTime
- Structure and primary key: time_key (HHMMSS integer).
- Data types: integer for keys, time for time fields, tiny integers for hour/minute/second, char for AM/PM, varchar for time_of_day and rush hour flag.
- Business rule derivations:
  - Time-of-day segmentation by hour ranges.
  - Rush hour flag based on peak hours.
- Typical analytical queries: time-of-day patterns, rush-hour impact, shift-based analysis.

```mermaid
classDiagram
class DimTime {
+int time_key
+time full_time
+tinyint hour
+tinyint minute
+tinyint second
+char am_pm
+varchar time_of_day
+boolean is_rush_hour
}
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L34-L44)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L34-L44)

### DimLocation
- Structure and primary key: location_key (surrogate), natural key: location_id (ODS reference).
- Data types: integers for keys, decimals for coordinates, varchar for textual attributes, boolean for current flag.
- Business rule derivations:
  - Region (Urban/Suburban/Rural) derived from geographic characteristics.
  - Traffic density rating derived from location metrics.
  - SCD Type 2-like handling via effective/expiration dates and is_current.
- Typical analytical queries: hotspot analysis, regional comparisons, urban/rural differences.

```mermaid
classDiagram
class DimLocation {
+int location_key
+int location_id
+decimal latitude
+decimal longitude
+varchar wkt
+varchar road_name
+varchar city
+varchar district
+varchar state
+varchar postal_code
+varchar region
+varchar traffic_density_rating
+date effective_date
+date expiration_date
+boolean is_current
}
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L46-L63)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L46-L63)

### DimWeather
- Structure and primary key: weather_key (surrogate), natural key: weather_id (ODS reference).
- Data types: integers for keys, decimals for temperature/precipitation/wind, integers for visibility, varchar for categories/description.
- Business rule derivations:
  - Categories derived from measured values (temp, precipitation, visibility, wind).
- Typical analytical queries: weather impact on severity, correlation analysis by category.

```mermaid
classDiagram
class DimWeather {
+int weather_key
+int weather_id
+varchar temp_range
+varchar precipitation_level
+varchar visibility_level
+varchar wind_level
+varchar weather_category
+varchar weather_desc
}
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L65-L75)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L65-L75)

### DimVehicle
- Structure and primary key: vehicle_key (surrogate), natural key: vehicle_id (ODS reference).
- Data types: integers for keys and year, varchar for type/make/model, varchar for derived categories.
- Business rule derivations:
  - Vehicle age category derived from vehicle_year.
  - Vehicle category derived from type.
- Typical analytical queries: vehicle type impact, age-related risk analysis.

```mermaid
classDiagram
class DimVehicle {
+int vehicle_key
+int vehicle_id
+varchar vehicle_type
+varchar vehicle_make
+varchar vehicle_model
+int vehicle_year
+varchar vehicle_age_category
+varchar vehicle_category
}
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L77-L87)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L77-L87)

### DimPerson
- Structure and primary key: person_key (surrogate), natural key: person_id (ODS reference).
- Data types: integers for keys and age, varchar for role/sex/injury severity, varchar for derived age group.
- Business rule derivations:
  - Age group derived from age ranges.
- Typical analytical queries: role-based analysis, age/gender demographics, injury severity distribution.

```mermaid
classDiagram
class DimPerson {
+int person_key
+int person_id
+varchar role
+int age
+varchar age_group
+varchar sex
+varchar injury_severity
}
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L89-L98)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L89-L98)

### DimAccidentType
- Structure and primary key: accident_type_key (surrogate).
- Data types: varchar for severity/collision type/road/light conditions, boolean for alcohol involvement, varchar for derived category.
- Business rule derivations:
  - Derived category based on severity and other attributes.
- Typical analytical queries: severity breakdown, collision type analysis, alcohol involvement trends.

```mermaid
classDiagram
class DimAccidentType {
+int accident_type_key
+varchar severity
+varchar collision_type
+varchar road_condition
+varchar light_condition
+boolean alcohol_involved
+varchar accident_category
}
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L100-L109)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L100-L109)

## Dependency Analysis
The fact table FactAccident references all dimension tables via foreign keys. Bridge tables connect accidents to vehicles and persons. Aggregate tables precompute summaries for performance.

```mermaid
graph LR
DimDate --> FactAccident
DimTime --> FactAccident
DimLocation --> FactAccident
DimWeather --> FactAccident
DimAccidentType --> FactAccident
FactAccident --> BridgeAccidentVehicle
FactAccident --> BridgeAccidentPerson
FactAccident --> AggAccidentMonthly
FactAccident --> AggAccidentDaily
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L156-L206)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L206)

## Performance Considerations
- Indexes: Separate indexes on foreign keys in FactAccident improve join performance.
- Aggregate tables: Precomputed summaries reduce query cost for common analytics.
- Dimension population: Stored procedures populate DimDate and DimTime to ensure completeness and avoid duplicates.
- Concurrency: Optimistic locking and consistent lock ordering minimize contention during updates.
- Normalization vs. denormalization: Summary counts in the fact table balance normalization with query performance.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L38-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L97-L133)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L117-L119)

## Troubleshooting Guide
- Dimension population failures:
  - Verify stored procedures for DimDate and DimTime are executed with correct date ranges.
  - Check for duplicate keys and ensure ON DUPLICATE KEY UPDATE behavior is intended.
- Lookup mismatches:
  - Confirm DimAccidentType joins use all relevant attributes (severity, collision_type, road_condition, light_condition, alcohol_involved).
  - Validate DimLocation current-version join using is_current flag.
- Data quality checks:
  - Use verification queries to count records in ODS tables and sample joins to confirm relationships.
  - Monitor for null foreign keys in FactAccident indicating missing dimension rows.
- Concurrency issues:
  - Use optimistic locking with version columns for low-conflict updates.
  - Apply consistent lock ordering to prevent deadlocks.
  - Monitor lock waits and adjust timeouts as needed.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L286)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L78-L110)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L38-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L97-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The dimension tables in the Road Accident Analysis System are designed to support robust analytical queries through a star schema. Each dimension encapsulates a specific aspect of the domain, with derived attributes enabling deeper insights. The design balances normalization with performance via aggregate tables and indexes, and provides mechanisms for maintaining data quality and handling concurrency.

## Appendices

### Dimension Table Creation Examples
- DimDate: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L32)
- DimTime: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L34-L44)
- DimLocation: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L46-L63)
- DimWeather: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L65-L75)
- DimVehicle: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L77-L87)
- DimPerson: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L89-L98)
- DimAccidentType: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L100-L109)

### Data Population Procedures
- DimDate population: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L251)
- DimTime population: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L253-L286)
- FactAccident loading: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

### Lookup Patterns
- DimLocation current version: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L310)
- DimAccidentType composite match: See [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L312-L316)

### Operational Tables (Context)
- ODS tables and constraints: See [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- Sample data insertion: See [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L75)