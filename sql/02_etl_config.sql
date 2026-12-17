-- Purpose : Config table for the metadata-driven ADF pipeline.
--           The Lookup activity reads active tables from here and
--           ForEach copies each one. To add or skip a table, change
--           a row here instead of editing the pipeline.
-- Run     : After 01_create_schema_etl.sql

CREATE TABLE etl.config (
    table_name varchar(100) NOT NULL PRIMARY KEY,
    is_active  bit          NOT NULL DEFAULT 1
);
GO

-- Source tables loaded from the Olist CSVs
-- (remove 'order_reviews' if that table was not loaded)
INSERT INTO etl.config (table_name) VALUES
('customers'),
('orders'),
('order_items'),
('order_payments'),
('order_reviews'),
('products'),
('sellers'),
('product_category_name_translation');
GO

-- Column the incremental load uses to detect new/changed rows.
-- Added in a separate batch because a new column cannot be used
-- in the same batch that creates it.
ALTER TABLE etl.config ADD watermark_column varchar(100) NULL;
GO

UPDATE etl.config SET watermark_column = 'last_modified';
GO

SELECT * FROM etl.config;
GO
