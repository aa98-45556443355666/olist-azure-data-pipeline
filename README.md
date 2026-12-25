# Olist Azure Data Pipeline

Incremental ETL pipeline on Azure: Azure SQL (source) → Azure Data Factory → ADLS Gen2 (Parquet), with config-driven, watermark-based loads.

**Status:** In progress — daily scheduled incremental load with failure handling, run logging, email alerts, source validation and Key Vault secrets. Next: Git integration for ADF.

**Stack:** Azure SQL Database, Azure Data Factory, ADLS Gen2, (upcoming) Azure Databricks, Delta Lake, Power BI
## How the incremental load works
1. `lkp_config` reads active tables from `etl.config`.
2. For each table, two Lookups get the old watermark (`etl.watermark`) and the new one (`MAX(last_modified)`).
3. Copy moves only rows where old < last_modified <= new into ADLS (`bronze/olist_sql_incr/<table>/`).
4. On success, `etl.usp_update_watermark` saves the new watermark.

## Security
- No credentials in code or in this repository.
- ADLS Gen2: accessed with the Data Factory managed identity (Storage Blob Data Contributor).
- Azure SQL: password stored in Azure Key Vault; ADF reads it at runtime (Key Vault Secrets User role).
