-- Purpose : Stores, per table, the last last_modified value already
--           copied to ADLS. Each run copies rows between the old
--           watermark and the new MAX(last_modified), then updates it.
-- Notes   : Starts at 1900-01-01 so the first run copies all rows.
-- Run     : After 03_add_last_modified.sql

CREATE TABLE etl.watermark (
    table_name      varchar(100) NOT NULL PRIMARY KEY,
    watermark_value datetime2    NOT NULL
);
GO

INSERT INTO etl.watermark (table_name, watermark_value)
SELECT table_name, '1900-01-01'
FROM etl.config;
GO

SELECT * FROM etl.watermark;
GO
