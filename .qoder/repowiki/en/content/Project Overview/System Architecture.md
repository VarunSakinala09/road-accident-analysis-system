# System Architecture

<cite>
**Referenced Files in This Document**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql)
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd)
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md)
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
10. [Appendices](#appendices)

## Introduction
This document describes the architecture of the Integrated Road Accident Analysis System, focusing on a dual-layer design that separates operational OLTP (Online Transaction Processing) and analytical OLAP (Online Analytical Processing) workloads. The system maintains two distinct databases:
- DBMS: Operational OLTP database for real-time accident reporting and transaction processing.
- DBMS_DW: Data warehouse database implementing a star schema for historical analysis and reporting.

The architecture ensures operational efficiency for live incident capture and robust analytical capabilities for trend analysis, forecasting, and strategic decision-making.

## Project Structure
The repository organizes the system around:
- Operational database schema and procedures under database/schema and database/transactions.
- Concurrency control mechanisms under database/concurrency-control.
- Data warehouse star schema and ETL procedures under data-warehouse.
- ER diagram documentation under docs/er-diagrams.
- Normalization analysis and sample data under database/normalization and scripts.

```mermaid
graph TB
subgraph "Operational Layer (DBMS)"
OLTP_DB["Operational Database"]
OLTP_Schema["Schema Scripts"]
OLTP_Trans["Transaction Procedures"]
OLTP_Conc["Concurrency Control"]
end
subgraph "Analytical Layer (DBMS_DW)"
DW_DB["Data Warehouse Database"]
DW_Schema["Star Schema"]
DW_ETL["ETL Procedures"]
DW_Agg["Aggregate Tables"]
end
OLTP_DB --> DW_DB
OLTP_Schema --> DW_Schema
OLTP_Trans --> DW_ETL
OLTP_Conc --> DW_Agg
```

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Core Components
- Operational OLTP Database (DBMS):
  - Core entities: Location, Weather, Accident, Vehicle, Person.
  - Foreign key relationships enforce referential integrity.
  - Transactions encapsulate atomic operations for registering, updating, and deleting accident records.
  - Concurrency control strategies support high-throughput, low-latency operations.

- Data Warehouse Database (DBMS_DW):
  - Star schema with dimension tables (Date, Time, Location, Weather, Vehicle, Person, Accident Type) and fact table (FactAccident).
  - Bridge tables support many-to-many relationships (Accident-Vehicle, Accident-Person).
  - Aggregate tables accelerate common analytical queries.
  - ETL stored procedures populate dimensions and facts from the operational database.

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L175)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L34-L131)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

## Architecture Overview
The system employs a dual-layer architecture:
- OLTP Layer (DBMS): Handles real-time incident capture, updates, and operational queries. It prioritizes low latency and high availability.
- OLAP Layer (DBMS_DW): Provides historical analysis, reporting, and trend evaluation. It optimizes for read-heavy analytical workloads.

```mermaid
graph TB
subgraph "Operational OLTP (DBMS)"
A1["Accident"]
A2["Location"]
A3["Weather"]
A4["Vehicle"]
A5["Person"]
TX["Transaction Procedures"]
CONC["Concurrency Control"]
end
subgraph "Analytical OLAP (DBMS_DW)"
D1["DimDate"]
D2["DimTime"]
D3["DimLocation"]
D4["DimWeather"]
D5["DimVehicle"]
D6["DimPerson"]
D7["DimAccidentType"]
F1["FactAccident"]
BR1["BridgeAccidentVehicle"]
BR2["BridgeAccidentPerson"]
AGG1["AggAccidentMonthly"]
AGG2["AggAccidentDaily"]
ETL["ETL Procedures"]
end
A1 --- A2
A1 --- A3
A4 --- A1
A5 --- A1
A1 --> F1
A2 --> D3
A3 --> D4
A4 --> D5
A5 --> D6
A1 --> D7
F1 --> D1
F1 --> D2
F1 --> D3
F1 --> D4
F1 --> D7
BR1 --- F1
BR1 --- D5
BR2 --- F1
BR2 --- D6
TX --> ETL
CONC --> ETL
ETL --> F1
ETL --> AGG1
ETL --> AGG2
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L175)

## Detailed Component Analysis

### OLTP Layer: Operational Database (DBMS)
- Entities and Relationships:
  - Location, Weather, Accident, Vehicle, Person form a normalized relational model with foreign keys linking accidents to locations and weather, and associating vehicles and people to accidents.
  - Indexes optimize frequent queries by time, severity, location, and weather.

- Transaction Processing:
  - Stored procedures encapsulate atomic operations:
    - Registering a new accident with associated location and weather.
    - Adding vehicles and persons to an accident while updating summary counts.
    - Deleting an accident with cascading removal of related records.
    - Updating severity with validation and savepoint-based partial rollback.
    - Batch import with error handling.

- Concurrency Control:
  - Pessimistic locking (SELECT ... FOR UPDATE, SELECT ... FOR SHARE) prevents concurrent modifications and ensures consistency during reporting.
  - Optimistic locking with a version column avoids long-held locks and reduces contention.
  - Table-level locks support bulk operations.
  - Deadlock prevention through consistent lock ordering and configurable lock wait timeouts.
  - Isolation level demonstrations show trade-offs between consistency and concurrency.
  - Gap locking prevention via unique indexes and monitoring of lock waits.

```mermaid
sequenceDiagram
participant Client as "Reporting System"
participant Proc as "RegisterAccident"
participant Loc as "Location"
participant Wthr as "Weather"
participant Acc as "Accident"
Client->>Proc : "Call RegisterAccident(report_no, occurred_at, coords, road, city, severity, collision, weather, temp)"
Proc->>Loc : "Insert Location"
Loc-->>Proc : "location_id"
Proc->>Wthr : "Insert Weather"
Wthr-->>Proc : "weather_id"
Proc->>Acc : "Insert Accident (FKs set)"
Acc-->>Proc : "accident_id"
Proc-->>Client : "new_accident_id"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L14-L127)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L175)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L131)

### OLAP Layer: Data Warehouse (DBMS_DW)
- Star Schema Implementation:
  - Dimension tables: DimDate, DimTime, DimLocation, DimWeather, DimVehicle, DimPerson, DimAccidentType.
  - Fact table: FactAccident with foreign keys to dimensions and degenerate dimensions (e.g., report_no).
  - Bridge tables: BridgeAccidentVehicle and BridgeAccidentPerson resolve many-to-many relationships.
  - Aggregate tables: AggAccidentMonthly and AggAccidentDaily precompute summaries for performance.

- ETL Processes:
  - PopulateDimDate and PopulateDimTime generate reference dimensions.
  - LoadFactAccidents extracts recent operational data, joins with dimensional keys, and inserts into the fact table.
  - ETL timestamps and source metadata track provenance.

```mermaid
flowchart TD
Start(["ETL Trigger"]) --> PrepDates["PopulateDimDate(start_date, end_date)"]
PrepDates --> PrepTimes["PopulateDimTime()"]
PrepTimes --> Extract["LoadFactAccidents()"]
Extract --> JoinDims["Join with DimLocation/DimWeather/DimAccidentType"]
JoinDims --> InsertFacts["Insert into FactAccident"]
InsertFacts --> BuildAggs["Build Aggregates (Monthly/Daily)"]
BuildAggs --> End(["ETL Complete"])
```

**Diagram sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L320)

**Section sources**
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L15-L216)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L223-L320)

### Data Flow Between Systems
- Real-time ingestion:
  - Operational transactions create and update records in DBMS.Accident, DBMS.Location, DBMS.Weather, DBMS.Vehicle, and DBMS.Person.
- Historical analytics:
  - Scheduled or event-driven ETL loads DBMS_DW.FactAccident from DBMS, populating dimensional keys and measures.
- Reporting:
  - Analytical queries join FactAccident with dimensions and aggregates to produce dashboards and trend reports.

```mermaid
sequenceDiagram
participant Ops as "Operational DB (DBMS)"
participant OLTP as "OLTP Transactions"
participant DW as "DW DB (DBMS_DW)"
participant ETL as "ETL Procedures"
participant BI as "Analytics Reports"
OLTP->>Ops : "Write Incident Data"
Ops-->>ETL : "New/Updated Rows"
ETL->>DW : "Load FactAccident"
DW-->>BI : "Dimension Joins + Aggregates"
BI-->>BI : "Trend Analysis & Dashboards"
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L60)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L175)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L288-L320)

### Conceptual Overview
- ER Model:
  - The ER diagram illustrates relationships among Location, Weather, Accident, Vehicle, and Person, forming the foundation for the star schema’s fact and dimension tables.

```mermaid
erDiagram
LOCATION ||--o{ ACCIDENT : "occurs_at"
WEATHER ||--o{ ACCIDENT : "conditions_during"
ACCIDENT ||--o{ VEHICLE : "involves"
ACCIDENT ||--o{ PERSON : "involves"
```

**Diagram sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

**Section sources**
- [er_diagram.mmd](file://road-accident-analysis/docs/er-diagrams/er_diagram.mmd#L1-L67)

## Dependency Analysis
- Operational Dependencies:
  - Accident depends on Location and Weather via foreign keys.
  - Vehicle and Person depend on Accident via foreign keys.
  - Indexes on frequently filtered columns improve query performance.

- Analytical Dependencies:
  - FactAccident depends on all dimension tables and bridge tables.
  - Aggregate tables depend on FactAccident for precomputed metrics.
  - ETL procedures depend on operational tables and populate dimensional tables.

```mermaid
graph LR
ACC["Accident"] --> LOC["Location"]
ACC --> WTHR["Weather"]
VEH["Vehicle"] --> ACC
PER["Person"] --> ACC
ACC --> FAC["FactAccident"]
LOC --> FAC
WTHR --> FAC
ACC_TYPE["DimAccidentType"] --> FAC
BR1["BridgeAccidentVehicle"] --> FAC
BR2["BridgeAccidentPerson"] --> FAC
AGG1["AggAccidentMonthly"] --> FAC
AGG2["AggAccidentDaily"] --> FAC
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L175)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L105-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L115-L175)

## Performance Considerations
- OLTP Performance:
  - Unique indexes on report_no and selective indexes on time, severity, location, and weather reduce lock contention and improve query speed.
  - Optimistic locking minimizes long-held locks; pessimistic locking is reserved for critical updates.
  - Isolation levels configured per workload balance consistency and throughput.

- OLAP Performance:
  - Star schema and aggregate tables accelerate analytical queries.
  - Indexes on FactAccident foreign keys support fast joins.
  - ETL procedures batch loads and leverage dimensional keys to minimize scanning.

[No sources needed since this section provides general guidance]

## Troubleshooting Guide
- Deadlocks and Lock Contention:
  - Use consistent lock ordering and monitor lock waits via information schema queries.
  - Adjust lock wait timeouts to prevent indefinite blocking.

- Transaction Failures:
  - Utilize savepoints for partial rollbacks and validate business rules before committing.
  - Batch imports should handle exceptions and provide error counts.

- Concurrency Issues:
  - Prefer optimistic locking for low-conflict scenarios; use pessimistic locking only when necessary.
  - Ensure unique constraints on identifiers to avoid phantom gaps.

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L94-L139)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L183-L215)

## Conclusion
The dual-layer architecture cleanly separates operational OLTP and analytical OLAP concerns. The operational database ensures real-time reliability and responsiveness, while the data warehouse enables deep historical analysis and reporting. Together, they deliver both operational efficiency and strategic insights for road safety management.

[No sources needed since this section summarizes without analyzing specific files]

## Appendices

### Appendix A: Normalization and Design Justification
- The schema is verified to be in Third Normal Form, with intentional denormalizations for performance (e.g., summary counts in Accident).
- Recommendations include lookup tables for controlled vocabularies and potential geographic normalization for administrative boundaries.

**Section sources**
- [normalization_analysis.md](file://road-accident-analysis/database/normalization/normalization_analysis.md#L1-L176)

### Appendix B: Sample Data and Verification
- Sample datasets populate Location, Weather, Accident, Vehicle, and Person tables.
- Verification queries confirm record counts and demonstrate joins across entities.

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L11-L109)