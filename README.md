# Teamwork → Snowflake Data Pipeline
### ELT Pipeline using Fivetran + Snowflake + dbt

![Pipeline](https://img.shields.io/badge/Fivetran-ELT-00A1E0?style=flat-square&logo=fivetran)
![Snowflake](https://img.shields.io/badge/Snowflake-Data_Warehouse-29B5E8?style=flat-square&logo=snowflake)
![dbt](https://img.shields.io/badge/dbt-Transformations-FF694B?style=flat-square&logo=dbt)
![Status](https://img.shields.io/badge/Status-Production-brightgreen?style=flat-square)

---

## Overview

This project implements a fully automated **ELT (Extract, Load, Transform)** pipeline that ingests project management data from **Teamwork** into a **Snowflake** data warehouse via **Fivetran**, followed by downstream transformations using **dbt**.

The pipeline centralizes Teamwork operational data — covering projects, tasks, time tracking, team members, and milestones — enabling reliable, queryable datasets for reporting, analytics, and cross-functional visibility.

---

## Architecture

```
┌─────────────┐        ┌─────────────┐        ┌──────────────────────┐        ┌─────────────┐
│  Teamwork   │───────▶│   Fivetran  │───────▶│      Snowflake       │───────▶│     dbt     │
│  (Source)   │  API   │  Connector  │  Load  │  (Raw → Staging →    │ Trans- │ (Models &   │
│             │        │             │        │   Marts)             │  form  │  Tests)     │
└─────────────┘        └─────────────┘        └──────────────────────┘        └─────────────┘
```

**Flow:**
1. **Extract & Load** — Fivetran's native Teamwork connector syncs data incrementally via the Teamwork REST API into Snowflake raw schema
2. **Transform** — dbt models clean, normalize, and shape the raw tables into analytics-ready datasets
3. **Serve** — Final tables/views available for BI tools, ad-hoc queries, and downstream consumers

---

## Data Sources Ingested

| Teamwork Module | Key Entities | Notes |
|---|---|---|
| **Projects & Tasks** | Projects, Tasks, Sub-tasks, Task Lists, Status, Priority | Full hierarchy preserved |
| **Time Tracking** | Time Entries, Logged Hours, Billable vs Non-billable | Linked to tasks and users |
| **Users & Teams** | People, Companies, Roles, Team Membership | Supports cross-project user analysis |
| **Milestones & Deadlines** | Milestones, Due Dates, Completion Status | Enables delivery tracking |

---

## Tech Stack

| Layer | Tool | Purpose |
|---|---|---|
| **Source** | Teamwork | Project management platform |
| **Ingestion** | Fivetran | Managed ELT connector, incremental syncs |
| **Data Warehouse** | Snowflake | Cloud-native storage and compute |
| **Transformation** | dbt (Core / Cloud) | SQL-based modeling, testing, documentation |
| **Orchestration** | Fivetran Scheduler | Automated sync intervals |

---

## Snowflake Schema Design

```
TEAMWORK_DB
├── RAW                    ← Fivetran-managed, source-mirrored tables
│   ├── PROJECT
│   ├── TASK
│   ├── TIME_ENTRY
│   ├── PERSON
│   ├── COMPANY
│   ├── MILESTONE
│   └── ...
│
├── STAGING                ← dbt: cleaned, typed, renamed
│   ├── stg_projects
│   ├── stg_tasks
│   ├── stg_time_entries
│   ├── stg_users
│   └── stg_milestones
│
└── MARTS                  ← dbt: business-logic models
    ├── fct_time_entries
    ├── fct_tasks
    ├── dim_users
    ├── dim_projects
    └── dim_milestones
```

---

## Fivetran Configuration

- **Connector Type:** Teamwork (native connector)
- **Sync Mode:** Incremental where supported; full refresh for reference tables
- **Destination Schema:** `RAW`
- **Sync Frequency:** Configurable (e.g., every 6 hours)
- **Historical Sync:** Full backfill on initial setup

Fivetran handles:
- API authentication & rate limiting
- Schema drift detection
- Soft-delete tracking
- Automatic re-syncs on failure

---

## dbt Transformation Layer

### Staging Models
- Enforce consistent column naming conventions
- Cast data types (timestamps, booleans, nulls)
- Apply basic deduplication logic

### Mart Models
- `fct_time_entries` — grain: one row per time log; includes billable flag, duration, linked task/project/user
- `fct_tasks` — grain: one row per task; includes status, priority, assignee, completion timestamps
- `dim_users` — slowly changing attributes for people and team membership
- `dim_projects` — project metadata with company and owner context
- `dim_milestones` — milestone targets with on-time/late classification

### dbt Features Used
- **Sources** with freshness checks on raw Fivetran tables
- **Tests:** `not_null`, `unique`, `accepted_values`, referential integrity across dims/facts
- **Documentation:** `schema.yml` descriptions on all models and columns
- **Tags:** Models tagged by domain (`tasks`, `time`, `people`) for selective runs

---

## Getting Started

### Prerequisites
- Fivetran account with Teamwork connector enabled
- Snowflake account with appropriate RBAC configured
- dbt Core or dbt Cloud set up against the Snowflake target

### Snowflake Setup

```sql
-- Create warehouse, database, and roles
CREATE WAREHOUSE TEAMWORK_WH WITH WAREHOUSE_SIZE = 'X-SMALL' AUTO_SUSPEND = 60;
CREATE DATABASE TEAMWORK_DB;
CREATE SCHEMA TEAMWORK_DB.RAW;
CREATE SCHEMA TEAMWORK_DB.STAGING;
CREATE SCHEMA TEAMWORK_DB.MARTS;

-- Create Fivetran role
CREATE ROLE FIVETRAN_ROLE;
GRANT USAGE ON WAREHOUSE TEAMWORK_WH TO ROLE FIVETRAN_ROLE;
GRANT ALL ON DATABASE TEAMWORK_DB TO ROLE FIVETRAN_ROLE;
```

### Fivetran Setup

1. In Fivetran, create a new connector → select **Teamwork**
2. Authenticate with your Teamwork API key
3. Set destination to your Snowflake instance, schema = `RAW`
4. Enable the desired data tables and trigger an initial sync

### dbt Setup

```bash
# Clone the repo
git clone https://github.com/LakshmiTatavarty/Unified-Project-Management-Pipeline.git

cd teamwork-snowflake-pipeline

# Install dbt-snowflake
pip install dbt-snowflake

# Configure your profile (~/.dbt/profiles.yml)
# Then run:
dbt deps
dbt seed          # if applicable
dbt run
dbt test
dbt docs generate && dbt docs serve
```

---

## Key Design Decisions

**Why ELT over ETL?**
Pushing raw data into Snowflake first (via Fivetran) keeps the transformation logic version-controlled in dbt, making it auditable, testable, and easy to iterate on without re-extracting source data.

**Why Fivetran over custom ingestion?**
Teamwork's API has pagination quirks and rate limits that Fivetran handles out of the box. Building and maintaining a custom connector for this source would add operational overhead without meaningful benefit.

**Schema layering (Raw → Staging → Marts)**
Separating concerns across layers ensures raw data is always preserved for reprocessing, staging models are reusable across mart definitions, and marts expose clean, business-ready datasets to consumers.

---

## Project Structure

```
.
├── README.md
├── dbt_project.yml
├── profiles.yml.example
├── models/
│   ├── staging/
│   │   ├── schema.yml
│   │   ├── stg_projects.sql
│   │   ├── stg_tasks.sql
│   │   ├── stg_time_entries.sql
│   │   ├── stg_users.sql
│   │   └── stg_milestones.sql
│   └── marts/
│       ├── schema.yml
│       ├── fct_time_entries.sql
│       ├── fct_tasks.sql
│       ├── dim_users.sql
│       ├── dim_projects.sql
│       └── dim_milestones.sql
├── tests/
└── docs/
```

---

## Future Enhancements

- [ ] Add Airflow/Dagster orchestration layer for dbt run scheduling
- [ ] Implement Snowflake Dynamic Tables for near-real-time marts
- [ ] Build a BI layer (Metabase / Looker / Tableau) on top of mart models
- [ ] Add data quality alerting via dbt + Slack webhook
- [ ] Expand to additional Teamwork endpoints (Notebooks, Files, Risk)

---

## Author

**Lakshmi**
Senior Data Engineer
[LinkedIn](https://linkedin.com/in/yourprofile) · [GitHub](https://github.com/yourusername) · [Portfolio](https://yoursite.com)

---

*Built with Fivetran · Snowflake · dbt*
