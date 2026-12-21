# Shop Project

This personal portfolio project uses **Databricks, dbt Core and Python** to turn retail visit logs into data models for comparing stores, segmenting visitors and identifying peak hours.

## Architecture

```
CSV (store_visits.csv)
  │
  ▼
Python notebook ── load & clean ──▶ raw.raw_store_visits
  │
  ▼
dbt staging (view)
  └── stg_store_visits ── dedup, cast, quality flags
        │
        ▼
dbt core (tables)
  ├── fct_visits ─── one row per visit event
  ├── dim_stores ─── store dimension (category, city)
  └── dim_dates ──── calendar dimension (auto-generated)
        │
        ▼
dbt analytics (views)
  ├── mart_store_performance ── monthly KPIs per store
  ├── mart_user_journeys ────── user segmentation & recency
  └── mart_hourly_patterns ──── city × hour visit patterns
```

## Project Structure

```
shop_project/
├── dbt_project.yml
├── seeds/
│   └── store_visits.csv            # Sample seed data
├── scripts/
│   └── load_store_visits.py        # Databricks notebook: quality checks & loading
├── macros/
│   └── generate_schema_name.sql
├── models/
│   ├── staging/
│   │   ├── stg_store_visits.sql    # Dedup, standardize, add quality flags
│   │   ├── _src_store_visits.yml   # Source definition
│   │   └── _stg_store_visits.yml   # Column docs & tests
│   └── marts/
│       ├── core/
│       │   ├── fct_visits.sql      # Fact table (grain: visit event)
│       │   ├── dim_stores.sql      # Store dimension
│       │   ├── dim_dates.sql       # Date dimension (dynamic range)
│       │   └── _core_schema.yml
│       └── analytics/
│           ├── mart_store_performance.sql
│           ├── mart_user_journeys.sql
│           ├── mart_hourly_patterns.sql
│           └── _analytics_schema.yml
└── .gitignore
```

## Key Features

- **Data quality flags** — invalid/missing values are flagged (not dropped), so downstream consumers decide how to filter.
- **User segmentation** — users are classified as `power_user`, `regular`, `casual`, `dormant`, or `new` based on visit frequency and recency.
- **Temporal analysis** — visits are bucketed into morning/afternoon/evening/night and enriched with weekday/weekend context.
- **Incremental loading** — the Python loader supports both full reload and incremental merge (upsert on `visit_id`).

## Prerequisites

- [Databricks](https://databricks.com/) workspace with Unity Catalog
- [dbt-databricks](https://github.com/databricks/dbt-databricks) adapter
- Python 3.9+ (for the loading script)

## Setup

1. **Configure your dbt profile** (`~/.dbt/profiles.yml`):

   ```yaml
   shop_project:
     target: dev
     outputs:
       dev:
         type: databricks
         host: <your-databricks-host>
         http_path: <your-sql-warehouse-path>
         catalog: workspace
         schema: dev
         token: <your-token>
   ```

2. **Run the loader** (Databricks notebook):
   Upload `scripts/load_store_visits.py` to your workspace and run it to populate `workspace.raw.raw_store_visits`.

3. **Run dbt**:

   ```bash
   dbt seed      # load sample CSV data
   dbt run       # build all models
   dbt test      # run data quality tests
   ```

## License

This repository is public for portfolio review. No license for redistribution is granted.
