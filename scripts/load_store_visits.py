"""
Part 2 — Data Quality & Loading
================================
Databricks notebook that reads store_visits.csv from an external volume,
checks for quality issues, cleans the data, and loads it into a raw table.
"""

import pandas as pd

# ── Configuration ─────────────────────────────────────────────────────────

CSV_PATH = "/Volumes/workspace/raw/data/store_visits.csv"
TARGET_TABLE = "workspace.raw.raw_store_visits"
LOAD_MODE = "full"  # "full" or "incremental"


# ── Step 1: Read the CSV from the external volume ─────────────────────────

df = pd.read_csv(
    CSV_PATH,
    dtype={
        "visit_id": "string",
        "user_id": "string",
        "store_id": "string",
        "store_cat": "string",
        "city": "string",
        "duration_s": "string",
    },
    parse_dates=False,
)

print(f"Rows read: {len(df)}")


# ── Step 2: Quality checks and cleaning ───────────────────────────────────

# Remove exact duplicate rows
before = len(df)
df = df.drop_duplicates()
print(f"Exact duplicates removed: {before - len(df)}")

# Drop rows without a visit_id (unusable without a primary key)
before = len(df)
df = df.dropna(subset=["visit_id"])
print(f"Rows with null visit_id dropped: {before - len(df)}")

# Remove duplicate visit_ids, keeping the first occurrence
before = len(df)
df = df.drop_duplicates(subset=["visit_id"], keep="first")
print(f"Duplicate visit_ids removed: {before - len(df)}")

# Standardize city names: trim whitespace, title case
# "ROMA" / "roma" / " Roma " → "Roma"
df["city"] = df["city"].str.strip().str.title()

# Standardize store categories: trim whitespace, lowercase
# "Grocery" / "FASHION" → "grocery" / "fashion"
df["store_cat"] = df["store_cat"].str.strip().str.lower()

# Convert duration to number — invalid values become NaN
df["duration_s"] = pd.to_numeric(df["duration_s"], errors="coerce")

# Parse timestamps — unparseable values become NaT
df["timestamp"] = pd.to_datetime(df["timestamp"], errors="coerce")

# Report remaining quality issues (kept in the data, flagged later by dbt)
print(f"Null user_id:           {df['user_id'].isna().sum()}")
print(f"Null store_cat:         {df['store_cat'].isna().sum()}")
print(f"Invalid duration (<=0): {(df['duration_s'] <= 0).sum()}")
print(f"Rows after cleaning:    {len(df)}")


# ── Step 3: Create target table and load data ─────────────────────────────

# Ensure the schema and table exist in Unity Catalog
spark.sql("CREATE SCHEMA IF NOT EXISTS workspace.raw")

spark.sql(f"""
    CREATE TABLE IF NOT EXISTS {TARGET_TABLE} (
        visit_id    STRING,
        user_id     STRING,
        store_id    STRING,
        store_cat   STRING,
        city        STRING,
        `timestamp` TIMESTAMP,
        duration_s  DOUBLE
    )
""")

# Convert pandas DataFrame to Spark DataFrame for writing
spark_df = spark.createDataFrame(df)

if LOAD_MODE == "full":
    # Full reload: replace the entire table
    spark_df.write.mode("overwrite").saveAsTable(TARGET_TABLE)
    print("Full reload complete.")

else:
    # Incremental: MERGE (upsert) on visit_id
    # - existing visit_id → row gets updated
    # - new visit_id → row gets inserted
    # This avoids duplicates on re-runs and handles late-arriving data.
    spark_df.createOrReplaceTempView("new_data")
    spark.sql(f"""
        MERGE INTO {TARGET_TABLE} AS target
        USING new_data AS source
        ON target.visit_id = source.visit_id
        WHEN MATCHED THEN UPDATE SET *
        WHEN NOT MATCHED THEN INSERT *
    """)
    print("Incremental merge complete.")
