# ETL Procedures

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
This document provides comprehensive documentation for the ETL stored procedures that populate dimensional tables and load the fact table in the data warehouse. It focuses on:
- PopulateDimDate: dimension table population for calendar dates
- PopulateDimTime: dimension table population for time-of-day
- LoadFactAccidents: fact table loading from operational tables

It explains procedure parameters, execution logic, error handling, transaction management, ETL workflow, data transformation rules, scheduling recommendations, monitoring approaches, performance optimization, incremental loading strategies, and data quality validation.

## Project Structure
The ETL procedures are part of the data warehouse design and are implemented alongside the operational schema and sample data. The repository organizes the ETL logic within the data warehouse module and references the operational schema for source data.

```mermaid
graph TB
subgraph "Operational Layer (DBMS)"
OLTP_Accident["Accident"]
OLTP_Location["Location"]
OLTP_Weather["Weather"]
OLTP_Vehicle["Vehicle"]
OLTP_Person["Person"]
end
subgraph "Data Warehouse (DBMS_DW)"
DW_DimDate["DimDate"]
DW_DimTime["DimTime"]
DW_DimLocation["DimLocation"]
DW_DimWeather["DimWeather"]
DW_DimAccidentType["DimAccidentType"]
DW_FactAccident["FactAccident"]
DW_BridgeAV["BridgeAccidentVehicle"]
DW_BridgeAP["BridgeAccidentPerson"]
DW_AggMonthly["AggAccidentMonthly"]
DW_AggDaily["AggAccidentDaily"]
end
OLTP_Accident --> DW_FactAccident
OLTP_Location --> DW_DimLocation
OLTP_Weather --> DW_DimWeather
DW_FactAccident --> DW_DimDate
DW_FactAccident --> DW_DimTime
DW_FactAccident --> DW_DimLocation
DW_FactAccident --> DW_DimWeather
DW_FactAccident --> DW_DimAccidentType
DW_FactAccident --> DW_BridgeAV
DW_FactAccident --> DW_BridgeAP
DW_FactAccident --> DW_AggMonthly
DW_FactAccident --> DW_AggDaily
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L150)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L11-L127)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)

## Core Components
This section documents the three ETL stored procedures and their roles in the ETL pipeline.

- PopulateDimDate
  - Purpose: Populate the DimDate dimension table with a range of dates and derived attributes.
  - Parameters: start_date, end_date
  - Execution logic: Iterates from start_date to end_date, inserting date attributes and handling duplicates with an upsert strategy.
  - Error handling: No explicit error handling; relies on ON DUPLICATE KEY UPDATE to avoid failures.
  - Transaction management: Not wrapped in a transaction; consider wrapping in a transaction for consistency.

- PopulateDimTime
  - Purpose: Populate the DimTime dimension table with every minute of the day and derived attributes.
  - Parameters: None
  - Execution logic: Iterates through each minute of the day, computing time attributes and rush hour flags.
  - Error handling: No explicit error handling; uses ON DUPLICATE KEY UPDATE.
  - Transaction management: Not wrapped in a transaction; consider wrapping in a transaction for consistency.

- LoadFactAccidents
  - Purpose: Load the FactAccident fact table from the operational Accident table and related dimensions.
  - Parameters: None
  - Execution logic: Performs a SELECT with joins to dimension tables and inserts into the fact table. Filters recent records using a time window.
  - Error handling: No explicit error handling; consider adding a handler for robustness.
  - Transaction management: Not wrapped in a transaction; consider wrapping in a transaction for atomicity.

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L318)

## Architecture Overview
The ETL workflow transforms operational data into a dimensional model. The fact table captures measures and links to dimension tables. The procedures implement dimension population and fact loading.

```mermaid
sequenceDiagram
participant Scheduler as "Scheduler"
participant ProcDate as "PopulateDimDate"
participant ProcTime as "PopulateDimTime"
participant ProcLoad as "LoadFactAccidents"
participant OLTP as "DBMS.Accident"
participant DW as "DBMS_DW.FactAccident"
Scheduler->>ProcDate : Execute(start_date, end_date)
ProcDate->>DW : Upsert DimDate entries
Scheduler->>ProcTime : Execute()
ProcTime->>DW : Upsert DimTime entries
Scheduler->>ProcLoad : Execute()
ProcLoad->>OLTP : Read recent Accident records
ProcLoad->>DW : Insert FactAccident rows
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L318)

## Detailed Component Analysis

### PopulateDimDate
- Purpose: Build the DimDate dimension with daily attributes and weekend indicators.
- Parameters:
  - start_date: Starting date for population
  - end_date: Ending date for population
- Execution logic:
  - Loop over each day from start_date to end_date.
  - Compute date attributes (day of week, day name, day of month, day of year, week of year, month number/name, quarter, year, weekend flag).
  - Insert with ON DUPLICATE KEY UPDATE to avoid errors on existing keys.
- Error handling: None; relies on upsert.
- Transaction management: None; consider wrapping in a transaction to ensure atomicity across the loop.

```mermaid
flowchart TD
Start(["Procedure Entry"]) --> Init["Initialize current_date = start_date"]
Init --> Loop{"current_date <= end_date?"}
Loop --> |Yes| Compute["Compute date attributes"]
Compute --> Insert["Insert/Update DimDate row"]
Insert --> Advance["Set current_date = current_date + 1 day"]
Advance --> Loop
Loop --> |No| End(["Procedure Exit"])
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L251)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L251)

### PopulateDimTime
- Purpose: Build the DimTime dimension with minute-level attributes and time-of-day categorization.
- Parameters: None
- Execution logic:
  - Loop over each minute from 00:00:00 to 23:59:59.
  - Compute time attributes (hour, minute, second, AM/PM, time_of_day category, rush hour flag).
  - Insert with ON DUPLICATE KEY UPDATE.
- Error handling: None; relies on upsert.
- Transaction management: None; consider wrapping in a transaction.

```mermaid
flowchart TD
Start(["Procedure Entry"]) --> Init["Initialize current_time = '00:00:00'"]
Init --> Loop{"current_time < '24:00:00'?"}
Loop --> |Yes| Compute["Compute time attributes"]
Compute --> Insert["Insert/Update DimTime row"]
Insert --> Advance["Set current_time = current_time + 1 minute"]
Advance --> Loop
Loop --> |No| End(["Procedure Exit"])
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L253-L286)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L253-L286)

### LoadFactAccidents
- Purpose: Load the FactAccident fact table from the operational Accident table and related dimensions.
- Parameters: None
- Execution logic:
  - SELECT from DBMS.Accident with LEFT JOINs to DimLocation, DimWeather, and DimAccidentType.
  - Compute degenerate dimensions (date_key, time_key) from occurred_at.
  - Compute num_persons_involved via a correlated subquery.
  - Filter to recent records using a time window.
  - INSERT into FactAccident.
- Error handling: None; consider adding a handler for robustness.
- Transaction management: None; consider wrapping in a transaction for atomicity.

```mermaid
sequenceDiagram
participant Proc as "LoadFactAccidents"
participant OLTP as "DBMS.Accident"
participant DL as "DimLocation"
participant DW as "DimWeather"
participant DAT as "DimAccidentType"
participant FACT as "DBMS_DW.FactAccident"
Proc->>OLTP : SELECT recent Accident records
Proc->>DL : LEFT JOIN by location_id (is_current)
Proc->>DW : LEFT JOIN by weather_id
Proc->>DAT : LEFT JOIN by severity/collision/road/light/alcohol
Proc->>FACT : INSERT computed fact rows
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L318)

## Dependency Analysis
The ETL procedures depend on the operational schema and the data warehouse schema. The ER diagram illustrates the relationships among operational entities and how they map to the dimensional model.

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

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L11-L127)

## Performance Considerations
- Dimension population loops:
  - PopulateDimDate and PopulateDimTime iterate over large ranges; consider batching or partitioning to reduce lock contention and improve throughput.
  - Wrap loops in a transaction to ensure atomicity and reduce overhead from repeated commits.
- Fact loading:
  - The LoadFactAccidents procedure filters recent records using a time window; ensure appropriate indexes exist on the operational tables to support efficient filtering.
  - Consider limiting the number of rows processed per run and using a cursor or pagination strategy for very large datasets.
- Indexes and constraints:
  - The data warehouse schema defines indexes on FactAccident foreign keys; ensure these indexes are maintained and monitored for performance.
- Concurrency and locking:
  - Review locking strategies and isolation levels to minimize contention during ETL runs. Use consistent ordering and appropriate isolation levels as demonstrated in the concurrency control examples.
- Incremental loading:
  - Implement incremental strategies by tracking last processed timestamps and processing only new or updated records.
  - Use staging tables to stage data before applying transformations and bulk inserts.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Error handling:
  - The ETL procedures currently lack explicit error handlers. Add EXIT HANDLER blocks to roll back transactions and propagate exceptions, similar to patterns shown in the transaction examples.
- Deadlocks and lock waits:
  - Monitor lock waits and deadlocks using the provided queries and adjust locking strategies accordingly.
- Validation:
  - Compare counts between operational and dimensional tables to validate completeness.
  - Verify referential integrity by checking foreign key constraints and ensuring dimension keys exist before inserting facts.
- Logging and monitoring:
  - Track ETL execution duration, affected row counts, and any skipped records.
  - Schedule periodic validation queries to detect anomalies in data distribution.

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L28-L60)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
The ETL stored procedures provide a foundation for populating dimensional tables and loading the fact table. Enhancing them with explicit error handling, transaction management, and incremental strategies will improve reliability, performance, and maintainability. Aligning the ETL process with the operational schema and leveraging the dimensional model enables robust analytics and reporting.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Scheduling Recommendations
- PopulateDimDate: Run monthly or quarterly to cover future date ranges.
- PopulateDimTime: Run once during deployment; it is static.
- LoadFactAccidents: Run hourly or daily depending on data volume and latency requirements.

[No sources needed since this section provides general guidance]

### Monitoring Approaches
- Track execution logs and row counts for each procedure.
- Monitor query performance and index usage.
- Validate data quality with periodic audits against source data.

[No sources needed since this section provides general guidance]