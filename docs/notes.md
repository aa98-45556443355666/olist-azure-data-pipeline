## Incremental copy
- Two Lookups per table: old watermark (etl.watermark) and new watermark (MAX(last_modified)).
- Copy query picks rows where old < last_modified <= new.
- Watermarks are returned as text with CONVERT(varchar(27), ..., 121) so ADF keeps all 7 fractional digits; otherwise rows near the boundary can be skipped.
- Debug tip: Copy activity Input JSON shows the final SQL (sqlReaderQuery) with all values filled in.

## Watermark update
- Stored Procedure activity runs only on Copy Success, so a failed copy never moves the watermark (no data loss).
- Test: second run with no source changes copied 0 rows.
- Known gaps: UPDATE must set last_modified manually; deletes are not captured.
