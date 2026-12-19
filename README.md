# Olist Azure Data Pipeline

Incremental ETL pipeline on Azure: Azure SQL (source) → Azure Data Factory → ADLS Gen2 (Parquet), with config-driven, watermark-based loads.

**Status:** In progress — config-driven, watermark-based incremental load from Azure SQL to ADLS working. Next: error handling, logging, alerts.

**Stack:** Azure SQL Database, Azure Data Factory, ADLS Gen2, (upcoming) Azure Databricks, Delta Lake, Power BI
