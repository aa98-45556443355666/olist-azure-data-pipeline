## Incremental copy
- Two Lookups per table: old watermark (etl.watermark) and new watermark (MAX(last_modified)).
- Copy query picks rows where old < last_modified <= new.
- Watermarks are returned as text with CONVERT(varchar(27), ..., 121) so ADF keeps all 7 fractional digits; otherwise rows near the boundary can be skipped.
- Debug tip: Copy activity Input JSON shows the final SQL (sqlReaderQuery) with all values filled in.

## Watermark update
- Stored Procedure activity runs only on Copy Success, so a failed copy never moves the watermark (no data loss).
- Test: second run with no source changes copied 0 rows.
- Known gaps: UPDATE must set last_modified manually; deletes are not captured.

## Incremental load tests

| Test | Change in source | Expected | Actual |
|------|------------------|----------|--------|
| A | Insert 5 orders | orders = 5, others = 0 | orders = 5, others = 0 |
| B | No change | all = 0 |all = 0 |
| C | Update 3 orders + last_modified | orders = 3 | orders = 3 |
| C2 | Update without last_modified | 0 (missed) | 0 (missed)|
| D | Update 2 products + insert 1 order | products = 2, orders = 1 |products = 2, orders = 1 |
| E | Delete 1 order | 0 (not captured) |0 (not captured) |

Learnings:
- Each table keeps its own watermark.
- Changes without a last_modified update, and deletes, are not captured. Fixes: soft delete flag, or SQL Change Tracking / CDC.

## Error handling and skip-if-no-changes

- Dependency conditions: Success, Failure, Completion, Skipped.
- If a Failure path ends in an activity that succeeds, ADF can report the pipeline as Succeeded. A Fail activity at the end of the path marks the run Failed with a custom message.
- `if_has_changes` runs before Copy: it skips the table when the new watermark is empty (empty table) or equal to the old one (no changes). This avoids empty Parquet files and needless runs.
  - Alternative: check `rowsCopied > 0` after Copy (but the empty file is already written).
- Tests:
  | Test | Expected | Actual |
  |------|----------|--------|
  | No changes | If = False everywhere, no new files |If = False everywhere, no new files |
  | 2 new orders | Only orders copied (2), watermark updated | Only orders copied (2), watermark updated |
  | Broken copy query | Pipeline Failed, COPY_FAILED message, watermark unchanged | Pipeline Failed, COPY_FAILED message, watermark unchanged |
- In a parallel ForEach, one failed table does not stop the others; ForEach and the pipeline end as Failed.


## Run logging

- etl.run_log keeps one row per table per run (rows, watermark window, status, error). Monitor history expires; this table does not.
- Success log is written after the watermark update, so "Succeeded" means data and watermark are both committed.
- Failure path: sp_log_failure, then fail_copy. Logging first keeps the error; the Fail activity keeps the pipeline status Failed.
- Failed Copy output may not contain rowsRead/rowsCopied, so those parameters are passed as NULL on the failure path.
- Optional NoChanges rows show a table was checked, at the cost of a faster-growing log.

| Test | Expected | Actual |
|------|----------|--------|
| 2 new orders | orders: Succeeded, rows_copied = 2 | orders: Succeeded, rows_copied = 2 |
| Broken copy query | orders: Failed with error_message, pipeline Failed | orders: Failed with error_message, pipeline Failed |
| Fixed and rerun | orders: Succeeded, rows_copied = 1 | orders: Succeeded, rows_copied = 1 |

## Alerts and source validation

- Azure Monitor metric alert on "Failed pipeline runs" (> 0) emails me through action group ag-olist-email.
- ADF metrics count triggered runs only. Debug runs do not fire the alert, so the test used Trigger now.
- pl_csv_to_parquet: Get Metadata (Exists, Size, Last modified) runs before Copy. With the Exists field, a missing file returns exists = false instead of failing the activity.
- If the file is missing or empty, a Fail activity stops the run with SOURCE_FILE_MISSING.
- The incremental SQL pipeline already handles empty tables: if_has_changes is False for an empty new watermark and logs NoChanges.

| Test | Expected | Actual |
|------|----------|--------|
| Broken copy query, Trigger now | Run Failed, alert email | Run Failed, alert email |
| Fixed, Trigger now | Run Succeeded, pending row copied | Run Succeeded, pending row copied |
| CSV present | Copy runs | Copy runs |
| CSV name wrong | fail_missing_file, run Failed |fail_missing_file, run Failed |


## Scheduling and Key Vault

- tr_daily_incremental: schedule trigger, daily 06:30 IST. Triggers run only the published version, so every change needs Publish all.
- Key Vault (RBAC model):
  - Me: Key Vault Secrets Officer (create/update secrets).
  - ADF managed identity: Key Vault Secrets User (read only) — least privilege.
- ls_azuresql_olist reads the SQL password from secret sql-password through ls_keyvault. No password in ADF JSON or in this repo.
- Rotation: add a new secret version; ADF uses the latest version without pipeline changes.
- Storage already uses ADF managed identity (no secret at all). The same could be done for Azure SQL with a contained database user for the ADF identity.

## Git integration and incident report

- ADF connected to this repo: collaboration branch main, publish branch adf_publish, root folder /adf.
- Git mode: Save = commit to main; Publish = deploy to the live factory (and ARM templates to adf_publish). Triggers run the published version.
- Linked service JSON in the repo holds only a Key Vault reference, no password.
- Failure test: wrong secret version -> lkp_config failed, alert email arrived, no run_log row (logging gap). Details in docs/incident-report-1.md.

## End-to-end run
- Trigger now with changes in 3 tables: orders 5, customers 3, products 2 rows copied; other tables NoChanges.
- Retry (3 x 60 sec) on lkp_config handles the serverless database resume (incident-report-2.md).
- Screenshots added under docs/.

## ADF wrap-up
- README completed for the ADF ingestion stage.
- Azure credit used so far: $3.80, remaining: $196.20.
- Next: Azure Databricks within the remaining credit.

## Azure Databricks setup
- Workspace dbw-olist-workspace, Premium (+ Role-based access controls).
- Cluster: single node, Dedicated access mode, LTS runtime, Photon off, smallest 4-core VM, auto-terminate 15 min.
- current_catalog() = dbw_olist_workspace_7405618128052903 , current_schema() = default .
- Notebooks are kept in the repo's databricks/ folder through a Databricks Git folder (GitHub fine-grained token, this repo only, contents read/write). The token is stored in Databricks, never in the repo.

## Databricks access to ADLS
- Access Connector ac-olist-dbw (system-assigned managed identity) has Storage Blob Data Contributor on the storage account.
- Unity Catalog: storage credential cred_olist_adls (the connector) + external locations ext_bronze, ext_silver, ext_gold.
- Notebooks read/write abfss:// paths directly; no keys, tokens or secrets in code.

## PySpark basics on bronze
- Delivered orders: 96478; avg delivery days: 12.5; late: 8.1%; delivered rows without a delivery date: 8.
- Join orders → order_items changes the grain from order to order item: 96478 → 110197 rows.
- Check: sum over categories (13221498.11) = sum of delivered items (13221498.11).
- Broadcast join for the small category translation table avoids a shuffle.

## Bronze to silver (Delta)
- Source: bronze/olist_sql_incr (the first incremental run copied all rows, later runs added changes), so one folder holds every version with last_modified.
- Per table: trim strings, empty → NULL, cast dates/numbers, lowercase category and city names, drop rows with a NULL business key, keep the latest row per key (row_number over last_modified desc), add _source_file and _ingested_at.
- Written as Delta to silver/olist/<table> (overwrite).
- Report:
  | table | bronze_rows | duplicates_removed | silver_rows |
  |-------|-------------|--------------------|-------------|
  | orders | 198903 | 99444 | 99459 |
  | order_items | 225300 | 112650 | 112650 |
  | customers | 198885 | 99444 | 99441 |
  | order_payments | 207772 | 103886 | 103886 |
  | order_reviews | 198448 | 99224 | 99224 |
  | products | 65906 | 32955 | 32951 |
  | sellers | 6190 | 3095 | 3095 |
  | product_category_name_translation | 144 | 72 | 72 |

## Incremental silver with Delta MERGE
- Shared cleaning code in nb_silver_common (loaded with %run) so full build and incremental use the same logic.
- New bronze files are picked by _metadata.file_modification_time > last processed time, stored per table in a Delta control table (silver/_control/file_watermark).
- MERGE on the business key: update only when the source row is newer (s.last_modified > t.last_modified), insert when not matched.
- The control table is updated only after a successful MERGE, so a failed run re-reads the same files (no data loss).
- Test: 3 new + 2 updated orders → inserted 3, updated 2; duplicates 0; rerun changed nothing (idempotent).
