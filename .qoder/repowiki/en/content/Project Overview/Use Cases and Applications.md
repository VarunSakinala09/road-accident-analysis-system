# Use Cases and Applications

<cite>
**Referenced Files in This Document**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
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
This document describes the use cases and applications of the Integrated Road Accident Analysis System (IRAAA). It focuses on how the system supports real-time accident reporting and management, historical trend analysis, emergency response optimization, infrastructure planning, and policy development. It also explains how different stakeholders—emergency responders, analysts, administrators, and planners—benefit from the system, and provides practical scenarios such as hotspot identification, seasonal trend analysis, weather impact assessment, and resource allocation optimization.

## Project Structure
The repository organizes the system around:
- An operational database (OLTP) containing core entities for accidents, locations, weather, vehicles, and people
- A data warehouse (DW) with a star schema for analytics and reporting
- Scripts for sample data, transactions, concurrency control, and normalization analysis
- ER diagrams for conceptual modeling

```mermaid
graph TB
subgraph "Operational Database (OLTP)"
LOC["Location"]
WEA["Weather"]
ACC["Accident"]
VEH["Vehicle"]
PER["Person"]
end
subgraph "Data Warehouse (DW)"
DDATE["DimDate"]
DTIME["DimTime"]
DLOC["DimLocation"]
DWEA["DimWeather"]
DVEH["DimVehicle"]
DPERS["DimPerson"]
DAT["DimAccidentType"]
FACT["FactAccident"]
BR1["BridgeAccidentVehicle"]
BR2["BridgeAccidentPerson"]
AGGM["AggAccidentMonthly"]
AGGD["AggAccidentDaily"]
end
ACC --> LOC
ACC --> WEA
ACC < --> VEH
ACC < --> PER
FACT --> DDATE
FACT --> DTIME
FACT --> DLOC
FACT --> DWEA
FACT --> DAT
FACT < --> DVEH
FACT < --> DPERS
BR1 --> FACT
BR1 --> DVEH
BR2 --> FACT
BR2 --> DPERS
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
- Operational Entities (OLTP):
  - Location: Geographical coordinates and address fields
  - Weather: Meteorological conditions at time and place
  - Accident: Incident record with severity, collision type, road/light conditions, weather linkage, and counts
  - Vehicle: Involved vehicles with type/make/model/year
  - Person: Involved individuals with role, age, sex, and injury severity
- Data Warehouse (DW):
  - Dimension tables: Date, Time, Location, Weather, Vehicle, Person, Accident Type
  - Fact table: FactAccident with foreign keys, degenerate dimension (report number), and measures
  - Bridge tables: Many-to-many relationships between accidents and vehicles/people
  - Aggregate tables: Monthly and daily summaries for performance
- Transactions and Concurrency:
  - Stored procedures for registering accidents, adding vehicles/persons, deleting accidents, updating severity with audit, and batch imports
  - Locking strategies for pessimistic and optimistic concurrency, deadlock prevention, isolation levels, and monitoring

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L216)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L131)

## Architecture Overview
The system follows a classic OLTP-to-DW ETL pattern:
- OLTP captures real-time incident data
- DW stores dimensional data and aggregates for analytics
- ETL procedures populate the DW from OLTP
- Analysts query DW for insights; operational users query OLTP for live updates

```mermaid
sequenceDiagram
participant Ops as "Operational Users"
participant OLTP as "OLTP DB"
participant ETL as "ETL Procedures"
participant DW as "DW DB"
participant BI as "Analytics/Reporting"
Ops->>OLTP : "Register new accident<br/>Add vehicle/person"
OLTP-->>Ops : "Transaction commit"
ETL->>OLTP : "Select recent records"
OLTP-->>ETL : "Accident + related entities"
ETL->>DW : "Insert into FactAccident and bridge tables"
DW-->>BI : "Dimension and aggregate tables"
BI-->>Ops : "Dashboards, reports, alerts"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L97)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

## Detailed Component Analysis

### Real-Time Accident Reporting and Management
- Use Case: Emergency responders and dispatchers need immediate capture and updates of incidents.
- How the system supports it:
  - Transactions encapsulate atomic operations for registering accidents, adding vehicles and persons, and deleting incidents.
  - Stored procedures ensure data integrity and enforce business rules (e.g., fatal severity requires at least one fatality).
  - Indexes on frequently queried columns accelerate lookups during incident intake.
- Practical Scenarios:
  - Rapidly register a new incident with location and weather context
  - Add involved vehicles and persons with injury severity updates
  - Correct severity with audit and rollback capability

```mermaid
sequenceDiagram
participant Responder as "Emergency Responder"
participant Proc as "RegisterAccident"
participant OLTP as "OLTP DB"
Responder->>Proc : "Call with report_no, occurred_at, location, weather, severity"
Proc->>OLTP : "INSERT Location"
OLTP-->>Proc : "location_id"
Proc->>OLTP : "INSERT Weather"
OLTP-->>Proc : "weather_id"
Proc->>OLTP : "INSERT Accident"
OLTP-->>Proc : "accident_id"
Proc-->>Responder : "Success with new_accident_id"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L72)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L97)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L72)

### Historical Accident Trend Analysis
- Use Case: Analysts and planners analyze temporal patterns to inform policy and infrastructure decisions.
- How the system supports it:
  - DW star schema with Date and Time dimensions enables time-based slicing
  - FactAccident stores measures (fatalities, injuries, damage, response time)
  - Aggregate tables (monthly and daily) improve query performance
  - Sample queries demonstrate monthly trends, weather impact, and time-of-day patterns
- Practical Scenarios:
  - Seasonal trend analysis by month/year
  - Weather impact assessment (e.g., wet vs. dry roads)
  - Time-of-day analysis for rush-hour vs. off-peak patterns

```mermaid
flowchart TD
Start(["Query Request"]) --> SelectTime["Join DimDate/DimTime"]
SelectTime --> Filter["Filter by period/location/weather/time"]
Filter --> GroupBy["Group by time granularity"]
GroupBy --> Measures["Aggregate measures:<br/>count, sum, avg"]
Measures --> Output["Return trend results"]
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L372)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L206)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L372)

### Emergency Response Optimization
- Use Case: Dispatchers optimize response times and allocate resources based on incident characteristics.
- How the system supports it:
  - FactAccident includes response_time_minutes and severity metrics
  - Time dimension categorizes time-of-day and rush hours
  - Location dimension includes region and traffic density ratings
  - ETL loads recent incidents into DW for near-real-time dashboards
- Practical Scenarios:
  - Optimize resource allocation by time-of-day and region
  - Track average response times by location and weather conditions
  - Predict high-risk periods for proactive deployment

```mermaid
graph LR
FACT["FactAccident"] --> |response_time_minutes| Dash["Dispatcher Dashboard"]
FACT --> |severity_score| Dash
DTIME["DimTime"] --> Dash
DLOC["DimLocation"] --> Dash
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L35-L44)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L185-L215)

### Infrastructure Planning
- Use Case: Planners identify road safety hotspots and assess infrastructure needs.
- How the system supports it:
  - Location dimension provides city, road name, region, and traffic density
  - FactAccident aggregates counts and fatality rates by location
  - Aggregate tables support fast hotspot identification
- Practical Scenarios:
  - Hotspot identification by counting accidents per road segment
  - Compare fatality rates across regions and traffic density categories
  - Plan interventions (signaling, lighting, speed limits) based on repeated incidents

```mermaid
flowchart TD
A["Join FactAccident with DimLocation"] --> B["Group by city/road_name"]
B --> C{"Count > threshold?"}
C --> |Yes| D["Flag as hotspot"]
C --> |No| E["No action"]
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L350-L361)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L46-L63)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L150)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L206)

### Policy Development
- Use Case: Administrators and policymakers use evidence-based insights to draft regulations and allocate budgets.
- How the system supports it:
  - DW enables cross-cutting analysis across severity, weather, time, and location
  - Sample queries show comparative analyses for policy formulation
  - Aggregates support budget planning and resource allocation
- Practical Scenarios:
  - Assess impact of weather on accident rates to inform winter maintenance policies
  - Evaluate effectiveness of enforcement campaigns using time-series comparisons
  - Allocate funding to high-injury-severity corridors

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L326-L372)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L180-L206)

### Stakeholder Benefits
- Emergency Responders:
  - Rapid incident registration and updates
  - Real-time dashboards for resource deployment
- Analysts:
  - Historical trend analysis and forecasting
  - Comparative studies across time, weather, and geography
- Administrators:
  - Evidence-based policy decisions
  - Budget and resource planning
- Planners:
  - Infrastructure prioritization and intervention evaluation

[No sources needed since this section synthesizes benefits without analyzing specific files]

## Dependency Analysis
The system’s dependencies are primarily relational and dimensional:
- OLTP entities are linked via foreign keys
- DW depends on dimensional tables and FactAccident
- Bridge tables resolve many-to-many relationships
- ETL procedures depend on OLTP and DW schemas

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
string road_name
string city
string state
}
WEATHER {
int weather_id PK
datetime observed_at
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
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L150)

## Performance Considerations
- Indexes on OLTP tables accelerate incident intake and reporting
- DW indexes on fact keys improve analytical query performance
- Aggregate tables reduce compute overhead for frequent reports
- ETL stored procedures process recent data efficiently
- Concurrency control strategies minimize contention and deadlocks

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L24-L72)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L209-L216)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)

## Troubleshooting Guide
- Transaction Failures:
  - Use stored procedures with handlers to roll back on errors
  - Validate business rules (e.g., fatal severity requires at least one fatality)
- Concurrency Issues:
  - Apply pessimistic locking for critical updates
  - Use optimistic locking with version checks for low-conflict scenarios
  - Configure lock wait timeouts and monitor lock waits
- Deadlocks:
  - Enforce consistent lock ordering across tables
  - Keep transactions short and avoid user interaction inside transactions
- Data Quality:
  - Normalize lookup fields (severity, collision type, etc.) to reduce anomalies
  - Maintain referential integrity with foreign keys

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L32-L36)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L205-L212)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L131)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L151-L170)

## Conclusion
The Integrated Road Accident Analysis System provides a robust foundation for real-time operations and long-term insights. By combining OLTP incident management with a DW for analytics, the system enables stakeholders to act quickly during emergencies, analyze historical trends, optimize response operations, plan infrastructure improvements, and develop evidence-based policies. The included transactions, concurrency controls, and normalization analysis support reliability, scalability, and maintainability.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Practical Examples and Decision-Making Scenarios
- Hotspot Identification:
  - Use aggregated counts by city and road name to flag repeat locations
- Seasonal Trend Analysis:
  - Analyze monthly totals and averages to identify recurring patterns
- Weather Impact Assessment:
  - Compare injury and fatality rates across weather categories
- Resource Allocation Optimization:
  - Align staffing and equipment with time-of-day and regional risk profiles

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L350-L372)
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L31-L75)