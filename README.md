# Olist Azure Data Pipeline

Incremental ETL pipeline on Azure: Azure SQL (source) → Azure Data Factory → ADLS Gen2 (Parquet), with config-driven, watermark-based loads.

**Status:** In progress — config-driven, watermark-based incremental load from Azure SQL to ADLS working. Next: error handling, logging, alerts.

**Stack:** Azure SQL Database, Azure Data Factory, ADLS Gen2, (upcoming) Azure Databricks, Delta Lake, Power BI
## How the incremental load works
1. `lkp_config` reads active tables from `etl.config`.
2. For each table, two Lookups get the old watermark (`etl.watermark`) and the new one (`MAX(last_modified)`).
3. Copy moves only rows where old < last_modified <= new into ADLS (`bronze/olist_sql_incr/<table>/`).
4. On success, `etl.usp_update_watermark` saves the new watermark.
