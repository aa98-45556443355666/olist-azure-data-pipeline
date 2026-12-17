-- Purpose : Olist source tables have no "changed at" column, so this
--           adds last_modified to simulate change tracking for
--           watermark-based incremental loads.
-- Notes   : - Existing rows get the time this script runs, so the first
--             pipeline run behaves like a full load.
--           - DEFAULT fills the value only on INSERT. An UPDATE must set
--             last_modified = SYSUTCDATETIME() explicitly.
--           - Deleted rows are not captured by this approach.
-- Run     : After 02_etl_config.sql

ALTER TABLE dbo.customers ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_customers_last_modified DEFAULT SYSUTCDATETIME();

ALTER TABLE dbo.orders ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_orders_last_modified DEFAULT SYSUTCDATETIME();

ALTER TABLE dbo.order_items ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_order_items_last_modified DEFAULT SYSUTCDATETIME();

ALTER TABLE dbo.order_payments ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_order_payments_last_modified DEFAULT SYSUTCDATETIME();

ALTER TABLE dbo.order_reviews ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_order_reviews_last_modified DEFAULT SYSUTCDATETIME();

ALTER TABLE dbo.products ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_products_last_modified DEFAULT SYSUTCDATETIME();

ALTER TABLE dbo.sellers ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_sellers_last_modified DEFAULT SYSUTCDATETIME();

ALTER TABLE dbo.product_category_name_translation ADD last_modified datetime2 NOT NULL
    CONSTRAINT DF_pcnt_last_modified DEFAULT SYSUTCDATETIME();
GO
