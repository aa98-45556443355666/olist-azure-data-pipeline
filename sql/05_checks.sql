-- Purpose : Validation queries used while building the pipeline.
-- Run     : Any time, read-only.

-- 1. Row count per source table (compare with ADF "rows written")
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM dbo.customers
UNION ALL SELECT 'orders', COUNT(*) FROM dbo.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM dbo.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM dbo.order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM dbo.order_reviews   -- remove if not loaded
UNION ALL SELECT 'products', COUNT(*) FROM dbo.products
UNION ALL SELECT 'sellers', COUNT(*) FROM dbo.sellers
UNION ALL SELECT 'product_category_name_translation', COUNT(*) FROM dbo.product_category_name_translation;
GO

-- 2. Tables that have the last_modified column
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND COLUMN_NAME = 'last_modified';
GO

-- 3. Control tables
SELECT * FROM etl.config;
SELECT * FROM etl.watermark;
GO

-- 4. Incremental window preview for one table
--    (old watermark vs new watermark the pipeline will use)
SELECT watermark_value AS old_wm FROM etl.watermark WHERE table_name = 'orders';
SELECT MAX(last_modified) AS new_wm FROM dbo.orders;
GO
