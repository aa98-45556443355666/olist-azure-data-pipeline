-- Purpose : Run log for the incremental pipeline. One row per table per
--           run: rows read/copied, watermark window, status and error.
--           Written by ADF Stored Procedure activities:
--             - after the watermark update (Succeeded)
--             - on the Copy failure path, before the Fail activity (Failed)
--             - optionally on the If False branch (NoChanges)
-- Run     : After 06_usp_update_watermark.sql

CREATE TABLE etl.run_log (
    log_id         int IDENTITY(1,1) PRIMARY KEY,
    run_id         varchar(100)  NOT NULL,
    pipeline_name  varchar(200)  NOT NULL,
    table_name     varchar(100)  NOT NULL,
    rows_read      bigint        NULL,
    rows_copied    bigint        NULL,
    old_watermark  varchar(30)   NULL,
    new_watermark  varchar(30)   NULL,
    status         varchar(20)   NOT NULL,
    error_message  nvarchar(max) NULL,
    logged_at      datetime2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

CREATE PROCEDURE etl.usp_log_run
    @run_id        varchar(100),
    @pipeline_name varchar(200),
    @table_name    varchar(100),
    @rows_read     bigint        = NULL,
    @rows_copied   bigint        = NULL,
    @old_watermark varchar(30)   = NULL,
    @new_watermark varchar(30)   = NULL,
    @status        varchar(20),
    @error_message nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO etl.run_log (run_id, pipeline_name, table_name, rows_read,
        rows_copied, old_watermark, new_watermark, status, error_message)
    VALUES (@run_id, @pipeline_name, @table_name, @rows_read,
        @rows_copied, @old_watermark, @new_watermark, @status, @error_message);
END;
GO

-- Useful queries
-- Latest runs:
-- SELECT TOP 20 * FROM etl.run_log ORDER BY log_id DESC;
-- One pipeline run:
-- SELECT table_name, status, rows_copied, logged_at FROM etl.run_log WHERE run_id = '<run id>';
-- Failures in the last 7 days:
-- SELECT * FROM etl.run_log WHERE status = 'Failed' AND logged_at >= DATEADD(day, -7, SYSUTCDATETIME());
