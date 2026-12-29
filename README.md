# Olist Azure Data Pipeline

Config-driven, watermark-based incremental ETL on Azure: **Azure SQL Database → Azure Data Factory → ADLS Gen2 (Parquet)**, with failure handling, run logging, alerting and Key Vault secrets.

**Status:** ADF ingestion complete. In progress: Azure Databricks (workspace and cluster ready; next: secure ADLS access, then bronze → silver).

<!-- ## Architecture
![ADF architecture](docs/images/architecture-adf.png) -->

## Tech stack
Azure Data Factory · Azure SQL Database · ADLS Gen2 · Azure Key Vault · Azure Monitor · SQL · GitHub

## Dataset
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) — 8 tables (orders, order_items, customers, payments, reviews, products, sellers, category translation), loaded into Azure SQL as the source system.

## How the incremental load works
1. `lkp_config` reads active tables from `etl.config`.
2. For each table (ForEach, 4 in parallel), two Lookups get the old watermark (`etl.watermark`) and the new one (`MAX(last_modified)`).
3. `if_has_changes` skips the table when nothing changed or the table is empty — no empty files.
4. `copy_incremental` copies only rows where old < last_modified <= new into `bronze/olist_sql_incr/<table>/<table>_<timestamp>.parquet`.
5. On success, `etl.usp_update_watermark` saves the new watermark and `etl.usp_log_run` writes a run log row.

## Reliability
- **Watermark moves only after a successful copy**, so a failed run never skips data.
- **Failure path:** log the error to `etl.run_log`, then a Fail activity marks the run Failed with a clear message.
- **Retries:** 3 × 60 sec on the first SQL lookup to handle serverless database resume.
- **Alerts:** Azure Monitor emails on failed pipeline runs.
- **Source validation:** the CSV pipeline checks the file exists and is not empty (Get Metadata) before copying.
- **Scheduling:** daily trigger at 06:30 IST.

## Security
- No credentials in code or in this repository.
- ADLS Gen2 accessed with the Data Factory managed identity.
- Azure SQL password stored in Azure Key Vault; ADF has read-only access (Key Vault Secrets User).
- Azure Databricks: Unity Catalog storage credential backed by an Access Connector managed identity; external locations for bronze, silver and gold. No storage keys in notebooks.

## Control tables (Azure SQL, schema `etl`)
| Table | Purpose |
|-------|---------|
| `etl.config` | Which tables to load and their watermark column |
| `etl.watermark` | Last loaded `last_modified` value per table |
| `etl.run_log` | One row per table per run: rows, watermark window, status, error |

## Testing
Verified with inserts, updates, multi-table changes, deletes and failure cases — results in [docs/notes.md](docs/notes.md).
Example end-to-end run: orders [5], customers [3], products [2] rows copied; other tables skipped.

## Incidents
- [Incident 1](docs/incident-report-1.md): wrong SQL password after a Key Vault secret change.
- [Incident 2](docs/incident-report-2.md): scheduled run failed while the serverless database was paused.

## Known limitations
- Deletes are not captured (fix options: soft delete flag, Change Tracking / CDC).
- Updates are captured only when `last_modified` is updated.
- Bronze keeps every version of a changed row; deduplication happens later with Delta MERGE.

## Cost
Full ADF build cost about $ 3.80 of Azure credit (Cost Management). Serverless SQL auto-pause and a once-a-day trigger keep it low.

## Repository structure
- `adf/` – pipelines, datasets, linked services and triggers (ADF Git integration)
- `sql/` – control tables, stored procedures and test scripts
- `docs/` – notes, incident reports, screenshots
- `databricks/` – Databricks notebooks (synced through a Databricks Git folder)

## Next steps
Azure Databricks: bronze → silver (Delta, MERGE) → gold, orchestrated from ADF, with Power BI on top.
