# Getting Started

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
2. [Prerequisites](#prerequisites)
3. [MySQL Installation and Setup](#mysql-installation-and-setup)
4. [Database and Schema Creation](#database-and-schema-creation)
5. [Loading Sample Data](#loading-sample-data)
6. [Verifying System Functionality](#verifying-system-functionality)
7. [Basic Usage Examples](#basic-usage-examples)
8. [Concurrency and Transactions](#concurrency-and-transactions)
9. [Performance Considerations](#performance-considerations)
10. [Troubleshooting Guide](#troubleshooting-guide)
11. [Conclusion](#conclusion)

## Introduction
This guide helps database administrators and developers set up the Road Accident Analysis System quickly. It covers installing and configuring MySQL, creating the database and schema, loading sample data, verifying functionality, and running basic analytics. It also includes guidance on concurrency control, transactions, and troubleshooting common setup issues.

## Prerequisites
- MySQL Server installed and running (tested with MySQL 8.x)
- MySQL client access with sufficient privileges to create databases, tables, stored procedures, and triggers
- Basic familiarity with MySQL command-line client or a GUI tool (e.g., MySQL Workbench)
- Administrative access to configure MySQL session settings and storage engines

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L1-L264)

## MySQL Installation and Setup
- Install MySQL Community Server or MySQL Shell as appropriate for your platform
- Start the MySQL service and ensure it is reachable locally or remotely
- Connect using a MySQL client with administrative credentials
- Verify server version and engine support (InnoDB is used throughout the system)

[No sources needed since this section provides general guidance]

## Database and Schema Creation
Follow these steps to create the operational database and core schema:

1. Create the operational database
   - Run the database creation script to create the primary database used by the system
   - The script creates the operational database and switches to it

2. Create the core schema
   - Execute the schema creation script to build the main tables and relationships
   - The script defines tables for locations, weather, accidents, vehicles, and people
   - It establishes foreign key relationships and indexes for performance

3. Create the data warehouse schema (optional but recommended)
   - Run the star schema design script to create the data warehouse database and star schema
   - The script builds dimension tables, fact tables, bridge tables, and aggregate tables
   - It includes indexes and stored procedures for populating dimensions and loading facts

```mermaid
flowchart TD
Start(["Start"]) --> CreateDB["Create Operational DB<br/>Run 01_create_database.sql"]
CreateDB --> CreateSchema["Create Core Schema<br/>Run 01_create_database.sql"]
CreateSchema --> CreateDW["Create Data Warehouse<br/>Run star_schema_design.sql"]
CreateDW --> End(["Ready"])
```

**Diagram sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L1-L127)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L1-L373)

## Loading Sample Data
Load sample data to validate the schema and enable quick testing:

1. Switch to the operational database
2. Execute the sample data insertion script
   - The script inserts sample locations, weather records, accidents, vehicles, and people
   - It includes verification queries to confirm counts and joins

3. Optionally, run the verification queries embedded in the sample data script to confirm relationships

```mermaid
sequenceDiagram
participant Admin as "Admin"
participant MySQL as "MySQL Client"
participant DB as "DBMS (Operational)"
Admin->>MySQL : Connect to MySQL
MySQL->>DB : USE DBMS
Admin->>MySQL : Execute sample_data.sql
MySQL-->>Admin : Inserted sample records
Admin->>MySQL : Run verification queries
MySQL-->>Admin : Counts and sample joins
```

**Diagram sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L1-L110)

## Verifying System Functionality
After creating the database, schema, and loading sample data, verify the system:

- Confirm that all tables exist and have the expected structure
- Run the verification queries included in the sample data script to ensure relationships are intact
- Test basic joins between Accident, Location, Weather, Vehicle, and Person tables
- Validate that indexes exist on frequently queried columns

```mermaid
flowchart TD
VerifyStart(["Verification Start"]) --> Counts["Run verification counts"]
Counts --> Joins["Run sample join query"]
Joins --> Indexes["Confirm indexes exist"]
Indexes --> VerifyEnd(["Verification Complete"])
```

**Diagram sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L78-L110)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L68-L72)

**Section sources**
- [sample_data.sql](file://road-accident-analysis/scripts/sample_data.sql#L78-L110)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L68-L72)

## Basic Usage Examples
The system provides stored procedures to manage data consistently. Use these examples to register new accidents, add vehicles and people, and delete accidents:

- Register a new accident with location and weather details
- Add a vehicle to an existing accident
- Add a person to an existing accident
- Delete an accident and its related records

These stored procedures ensure atomicity and consistency across related tables.

```mermaid
sequenceDiagram
participant User as "User"
participant MySQL as "MySQL Client"
participant Proc as "Stored Procedure"
User->>MySQL : CALL RegisterAccident(...)
MySQL->>Proc : Execute registration
Proc-->>MySQL : Accident ID
MySQL-->>User : New accident ID
```

**Diagram sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)

**Section sources**
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L16-L62)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L71-L99)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L108-L142)
- [transaction_examples.sql](file://road-accident-analysis/database/transactions/transaction_examples.sql#L152-L175)

## Concurrency and Transactions
The system includes examples and strategies for handling concurrent access and maintaining data integrity:

- Pessimistic locking with SELECT ... FOR UPDATE and SELECT ... FOR SHARE
- Optimistic locking with a version column and stored procedures
- Table-level locks for bulk operations
- Deadlock prevention through consistent lock ordering
- Isolation level demonstrations and best practices
- Stored procedures for incrementing counters and handling concurrent updates
- Monitoring lock waits and lock status

```mermaid
flowchart TD
Start(["Concurrent Operation"]) --> ChooseLock{"Choose Locking Strategy"}
ChooseLock --> |High contention| Pessimistic["Pessimistic Locking"]
ChooseLock --> |Low contention| Optimistic["Optimistic Locking"]
Pessimistic --> Deadlock["Consistent Lock Ordering"]
Optimistic --> Version["Version Check"]
Deadlock --> Isolation["Appropriate Isolation Level"]
Version --> Isolation
Isolation --> End(["Operation Complete"])
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L29)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L38-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L175)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L12-L29)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L38-L69)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L99-L133)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L144-L175)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L182-L210)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Performance Considerations
- Indexes are defined on frequently queried columns to improve query performance
- The star schema design includes indexes on fact table foreign keys and aggregate tables
- Consider partitioning or materialized views for very large datasets
- Use EXPLAIN to analyze query plans and ensure index usage
- Monitor slow queries and add targeted indexes as needed

**Section sources**
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L24-L27)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L43-L45)
- [01_create_database.sql](file://road-accident-analysis/database/schema/01_create_database.sql#L68-L72)
- [star_schema_design.sql](file://road-accident-analysis/data-warehouse/star_schema_design.sql#L212-L216)

## Troubleshooting Guide
Common setup issues and resolutions:

- Cannot connect to MySQL
  - Verify MySQL service is running
  - Check host/port configuration and firewall settings
  - Ensure credentials are correct

- Permission denied when creating database or tables
  - Use an account with sufficient privileges (CREATE, ALTER, DROP, INDEX, INSERT)
  - Grant privileges if necessary

- Foreign key constraint failures
  - Ensure parent records exist before inserting child records
  - Check referential integrity constraints

- Deadlocks or lock timeouts
  - Review lock ordering and minimize transaction duration
  - Adjust innodb_lock_wait_timeout if needed
  - Use optimistic locking for low-conflict scenarios

- Stored procedure errors
  - Check procedure definitions and parameter types
  - Ensure required indexes exist for efficient operations

- Data warehouse ETL procedures
  - Verify that the operational database exists and contains data
  - Confirm that dimension tables are populated before loading facts

```mermaid
flowchart TD
Issue(["Issue Detected"]) --> Conn{"Connection Problem?"}
Conn --> |Yes| FixConn["Check service, host/port, credentials"]
Conn --> |No| Perm{"Permission Error?"}
Perm --> |Yes| FixPerm["Grant required privileges"]
Perm --> |No| FK{"Foreign Key Error?"}
FK --> |Yes| FixFK["Insert parent records first"]
FK --> |No| Deadlock{"Deadlock/Lock Timeout?"}
Deadlock --> |Yes| FixDeadlock["Adjust ordering/timeouts, use optimistic locking"]
Deadlock --> |No| ProcErr{"Stored Procedure Error?"}
ProcErr --> |Yes| FixProc["Review definitions and indexes"]
ProcErr --> |No| DWETL{"Data Warehouse ETL?"}
DWETL --> |Yes| FixDW["Ensure operational DB has data and dims populated"]
DWETL --> |No| Unknown["Unknown issue"]
FixConn --> End(["Resolved"])
FixPerm --> End
FixFK --> End
FixDeadlock --> End
FixProc --> End
FixDW --> End
Unknown --> End
```

**Diagram sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

**Section sources**
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L135-L139)
- [locking_strategies.sql](file://road-accident-analysis/database/concurrency-control/locking_strategies.sql#L226-L246)

## Conclusion
You have successfully installed and configured the Road Accident Analysis System. You can now register new accidents, add vehicles and people, run analytical queries against the star schema, and manage concurrency effectively. Use the troubleshooting guide for common issues and adjust performance tuning as your dataset grows.

[No sources needed since this section summarizes without analyzing specific files]