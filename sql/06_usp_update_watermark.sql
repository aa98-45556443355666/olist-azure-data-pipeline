-- Purpose : Updates a table's watermark after a successful incremental copy.
--           Called by the ADF Stored Procedure activity on the Copy
--           activity's Success path, so a failed copy never moves the
--           watermark forward (no data is skipped).
-- Notes   : Ignores NULL (empty source table) so the watermark is never
--           overwritten with NULL.
-- Run     : After 04_etl_watermark.sql

CREATE PROCEDURE etl.usp_update_watermark
    @table_name varchar(100),
    @new_value  datetime2
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE etl.watermark
    SET    watermark_value = @new_value
    WHERE  table_name = @table_name
      AND  @new_value IS NOT NULL;
END;
GO

-- Manual test
-- EXEC etl.usp_update_watermark @table_name = 'orders', @new_value = '2026-12-18 10:00:00';
-- SELECT * FROM etl.watermark WHERE table_name = 'orders';
