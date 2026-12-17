-- Purpose : Creates the 'etl' schema that holds pipeline control tables
--           (config, watermark, run_log).
-- Database: olistdb (Azure SQL Database)
-- Run     : Once, before any other script.

CREATE SCHEMA etl;
GO
