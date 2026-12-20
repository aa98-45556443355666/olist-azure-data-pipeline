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
