# Unified Project Management Analytics Pipeline

### Teamwork & MyIntervals → Fivetran → Snowflake → dbt

![Fivetran](https://img.shields.io/badge/Fivetran-ELT-00A1E0?style=flat-square)
![Snowflake](https://img.shields.io/badge/Snowflake-Data_Warehouse-29B5E8?style=flat-square)
![dbt](https://img.shields.io/badge/dbt-Transformations-FF694B?style=flat-square)
![Python](https://img.shields.io/badge/Python-Custom_Connector-3776AB?style=flat-square)
![Status](https://img.shields.io/badge/Pipeline-Production-brightgreen?style=flat-square)

---

## Overview

This project implements a fully automated **ELT pipeline** that ingests project management data from two sources — **Teamwork** (via Fivetran's native connector) and **MyIntervals** (via a custom-built Fivetran connector) — into a **Snowflake** data warehouse, with downstream transformations in **dbt**.

The end goal is a **unified analytics layer** that surfaces project, task, time tracking, and team data from both platforms in a single, consistent data model — enabling cross-tool reporting and end-user analytics without manual data stitching.

---

## Architecture

```
┌──────────────┐                         ┌─────────────────────────────────────────┐
│  Teamwork    │── Fivetran Native ──────▶│                                         │
│  (Source 1)  │   Connector             │           Snowflake                     │
└──────────────┘                         │                                         │
                                         │  RAW (Fivetran-managed)                 │
┌──────────────┐                         │  ├── TEAMWORK schema                    │
│  MyIntervals │── Fivetran Custom ──────▶│  └── MYINTERVALS schema                │
│  (Source 2)  │   Connector (Python)    │                                         │
└──────────────┘                         │  STAGING (dbt views)                    │
                                         │  ├── stg_teamwork__*                    │
                                         │  └── stg_myintervals__*                 │
                                         │                                         │
                                         │  MARTS (dbt tables)                     │
                                         │  ├── fct_time_entries  (unified)        │
                                         │  ├── fct_tasks                          │
                                         │  ├── dim_projects      (unified)        │
                                         │  ├── dim_users                          │
                                         │  └── dim_milestones                     │
                                         └──────────────────┬──────────────────────┘
                                                            │
                                                            ▼
                                                   BI / Analytics Tools
```

---

## Data Sources

### Source 1 — Teamwork (Fivetran Native Connector)

| Module | Key Tables | Notes |
|---|---|---|
| Projects & Tasks | `project`, `task`, `task_list` | Full hierarchy — projects → lists → tasks → subtasks |
| Time Tracking | `time_entry` | Billable / non-billable flag, linked to task + user |
| Users & Teams | `person`, `company` | Team membership and company associations |
| Milestones | `milestone` | Deadlines and completion status per project |

### Source 2 — MyIntervals (Custom Fivetran Connector)

| Module | Key Tables | Notes |
|---|---|---|
| Projects | `project` | Includes budget hours |
| Tasks & Work Types | `task`, `worktype` | Tasks linked to work type categories |
| Time Tracking | `time` | Decimal hours, billable flag |
| People & Clients | `person`, `client` | Team members and client accounts |

> **Note:** The MyIntervals connector is built using the Fivetran SDK and the MyIntervals REST API. See [`fivetran_connector/`](./fivetran_connector/) for the full implementation.

---

## Tech Stack

| Layer | Tool | Purpose |
|---|---|---|
| Source 1 | Teamwork | Project management platform |
| Source 2 | MyIntervals | Time tracking & project management |
| Ingestion (native) | Fivetran | Managed connector for Teamwork |
| Ingestion (custom) | Fivetran SDK + Python | Custom connector for MyIntervals REST API |
| Data Warehouse | Snowflake | Cloud-native storage and compute |
| Transformation | dbt Core | SQL-based modelling, testing, documentation |
| CI | GitHub Actions | dbt compile + test on every PR |
| Orchestration | Fivetran Scheduler | Automated sync every 6 hours |

---

## Snowflake Schema Design

```
UNIFIED_PM_DB
│
├── TEAMWORK              ← Fivetran-managed (native connector)
│   ├── project
│   ├── task
│   ├── time_entry
│   ├── person
│   ├── company
│   └── milestone
│
├── MYINTERVALS           ← Fivetran-managed (custom connector)
│   ├── project
│   ├── task
│   ├── time
│   ├── person
│   └── client
│
├── STAGING               ← dbt views — clean, typed, renamed
│   ├── stg_teamwork__projects
│   ├── stg_teamwork__tasks
│   ├── stg_teamwork__time_entries
│   ├── stg_teamwork__users
│   ├── stg_teamwork__milestones
│   ├── stg_myintervals__projects
│   ├── stg_myintervals__tasks
│   ├── stg_myintervals__time_entries
│   └── stg_myintervals__users
│
└── MARTS                 ← dbt tables — business-ready, unified
    ├── fct_time_entries   (Teamwork + MyIntervals unified)
    ├── fct_tasks          (Teamwork)
    ├── dim_projects       (Teamwork + MyIntervals unified)
    ├── dim_users          (Teamwork + MyIntervals unified)
    └── dim_milestones     (Teamwork)
```

---

## Project Structure

```
unified-pm-analytics-pipeline/
│
├── fivetran_connector/          # Custom MyIntervals connector
│   ├── connector.py             # Main connector — schema(), update(), fetch_all()
│   ├── config.sample.json       # Connector config template (no secrets)
│   └── requirements.txt
│
├── snowflake/
│   └── setup/
│       └── 01_initial_setup.sql # Warehouses, databases, schemas, roles, users
│
├── models/
│   ├── staging/
│   │   ├── sources.yml          # Source definitions + freshness checks
│   │   ├── stg_teamwork__projects.sql
│   │   ├── stg_teamwork__tasks.sql
│   │   ├── stg_teamwork__time_entries.sql
│   │   ├── stg_myintervals__projects.sql
│   │   ├── stg_myintervals__tasks.sql
│   │   └── stg_myintervals__time_entries.sql
│   │
│   └── marts/
│       ├── schema.yml           # Model docs + tests
│       ├── fct_time_entries.sql # Unified time log fact
│       ├── fct_tasks.sql
│       ├── dim_projects.sql     # Unified project dimension
│       ├── dim_users.sql
│       └── dim_milestones.sql
│
├── tests/                       # Custom dbt singular tests
├── seeds/                       # Reference / lookup data
├── docs/                        # Additional documentation
│
├── .github/
│   └── workflows/
│       └── dbt_ci.yml           # GitHub Actions — dbt compile + test on PR
│
├── dbt_project.yml
├── packages.yml                 # dbt_utils dependency
├── profiles.yml.example         # Safe-to-commit profile template
├── .gitignore
└── README.md
```

---

## Custom Fivetran Connector (MyIntervals)

The `fivetran_connector/connector.py` implements the three functions required by the Fivetran Connector SDK:

| Function | Purpose |
|---|---|
| `schema()` | Declares tables and column types for Fivetran to create in Snowflake |
| `update()` | Main sync function — fetches data, manages incremental state |
| `fetch_all()` | Paginates through the MyIntervals REST API |

**Key design decisions:**
- **Incremental sync** on `project`, `task`, and `time` using a `since` timestamp persisted in Fivetran state
- **Full refresh** on `person` and `client` (small reference tables, no cursor support)
- All ID fields are stringified at ingest to avoid type conflicts across sources in the unified marts
- HTTP Basic auth using the MyIntervals API token

---

## dbt Transformation Layer

### Staging Layer
- Enforces consistent column naming across both sources (e.g., `project_id`, `user_id`, `hours_logged`)
- Casts data types: timestamps, booleans, decimal hours
- Filters soft-deleted Fivetran rows (`_fivetran_deleted = false`)
- Each model is source-prefixed: `stg_teamwork__*` and `stg_myintervals__*`

### Marts Layer
- **Unified models** (`fct_time_entries`, `dim_projects`, `dim_users`) combine both sources with a `source_system` column for filtering
- Surrogate keys generated via `dbt_utils.generate_surrogate_key` on `(source_system, source_id)` to guarantee uniqueness across systems
- `project_status_normalised` maps source-specific status strings to a common vocabulary
- Billable / non-billable hours split as separate columns for easy aggregation

### dbt Features Used
- **Sources** with freshness checks on all raw Fivetran tables
- **Tests:** `unique`, `not_null`, `accepted_values`, referential integrity
- **dbt_utils** surrogate keys across unified models
- **Tags** for selective runs (`staging`, `marts`)
- **GitHub Actions CI** — dbt compile + test runs on every pull request

---

## Getting Started

### Prerequisites
- Fivetran account (Teamwork connector enabled + custom connector deployed)
- Snowflake account
- Python 3.11+
- dbt-snowflake

### 1. Snowflake Setup

```sql
-- Run snowflake/setup/01_initial_setup.sql as SYSADMIN
-- Creates: warehouses, databases, schemas, roles, and service users
```

### 2. Fivetran — Teamwork (Native)

1. In Fivetran → **Add connector** → select **Teamwork**
2. Authenticate with your Teamwork API key
3. Set destination database: `UNIFIED_PM_DB`, schema: `TEAMWORK`
4. Enable all tables and trigger an initial sync

### 3. Fivetran — MyIntervals (Custom Connector)

```bash
cd fivetran_connector
pip install fivetran-connector-sdk requests

# Copy and fill in config
cp config.sample.json config.json
# Edit config.json — add your MyIntervals API key

# Test locally
fivetran debug --configuration config.json
```

Then deploy to Fivetran:
1. Fivetran → **Add connector** → **Custom connector**
2. Upload `connector.py` + `requirements.txt`
3. Set destination: `UNIFIED_PM_DB`, schema: `MYINTERVALS`

### 4. dbt Setup

```bash
# Install dbt
pip install dbt-snowflake

# Set up profile
cp profiles.yml.example ~/.dbt/profiles.yml
# Edit with your Snowflake credentials

# Install packages
dbt deps

# Run full pipeline
dbt run
dbt test

# Generate and serve docs
dbt docs generate
dbt docs serve
```

### 5. Selective Runs

```bash
# Staging only
dbt run --select tag:staging

# Marts only
dbt run --select tag:marts

# Single model + all upstreams
dbt run --select +fct_time_entries

# Run tests for marts only
dbt test --select tag:marts
```

---

## Key Design Decisions

**Why ELT over ETL?**
Raw data lands in Snowflake first via Fivetran, keeping all transformation logic in version-controlled dbt. This means any model can be rebuilt from scratch without re-extracting from the source APIs.

**Why a custom connector for MyIntervals?**
MyIntervals is not a supported Fivetran connector. Rather than building a standalone ingestion script with its own scheduler and error handling, the custom connector approach keeps both sources on the same orchestration platform (Fivetran), the same destination (Snowflake), and the same observability dashboard.

**Why surrogate keys across sources?**
Teamwork and MyIntervals both use integer IDs that could collide. Generating surrogate keys on `(source_system, source_id)` ensures row-level uniqueness in unified fact and dimension tables without assumptions about source ID spaces.

**Schema layering (Raw → Staging → Marts)**
Separating concerns across layers means raw data is always preserved for reprocessing. Staging models are the canonical "clean" version of each source; mart models apply business logic on top. Nothing in the marts layer reads raw tables directly.

---

## Roadmap

- [ ] Complete MyIntervals staging models (`stg_myintervals__tasks`, `stg_myintervals__users`)
- [ ] Build `dim_users` — unified user dimension across both platforms
- [ ] Build `dim_milestones` — Teamwork milestone tracking
- [ ] Add dbt exposures for BI tool documentation
- [ ] Add Slack alerting on dbt test failures
- [ ] Evaluate Snowflake Dynamic Tables for near-realtime marts
- [ ] Add budget vs actuals model (MyIntervals budget hours vs logged hours)

---

## Security Notes

- `profiles.yml` is gitignored — use `profiles.yml.example` as a template
- `fivetran_connector/config.json` is gitignored — use `config.sample.json`
- Snowflake service users (`FIVETRAN_USER`, `DBT_USER`) follow least-privilege RBAC
- No source data is committed to this repository

---

## Author

**[Your Name]**
Senior Data Engineer
[LinkedIn](https://linkedin.com/in/yourprofile) · [GitHub](https://github.com/yourusername) · [Portfolio](https://yoursite.com)

---

*Built with Fivetran · Snowflake · dbt · Python*
