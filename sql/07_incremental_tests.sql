-- Purpose : Test scenarios used to verify the watermark-based incremental load.
-- Run     : Manually, one test at a time, running the ADF pipeline after each.

-- Test A: insert 5 new orders (expected: orders = 5 rows copied, others 0)
INSERT INTO dbo.orders (order_id, customer_id, order_status,
    order_purchase_timestamp, order_approved_at,
    order_delivered_carrier_date, order_delivered_customer_date,
    order_estimated_delivery_date)
SELECT TOP 5 CONCAT('test_', order_id), customer_id, order_status,
    order_purchase_timestamp, order_approved_at,
    order_delivered_carrier_date, order_delivered_customer_date,
    order_estimated_delivery_date
FROM dbo.orders
WHERE order_status = 'delivered'
ORDER BY order_id;

-- Test B: rerun with no changes (expected: 0 rows copied everywhere)

-- Test C: update 3 orders WITH last_modified (expected: orders = 3)
UPDATE dbo.orders SET order_status = 'canceled', last_modified = SYSUTCDATETIME()
WHERE order_id IN ('<id1>', '<id2>', '<id3>');

-- Test C2: update WITHOUT last_modified (expected: 0 -> change is missed)

-- Test D: change two tables (expected: products = 2, orders = 1)
UPDATE dbo.products
SET last_modified = SYSUTCDATETIME()
WHERE product_id IN (SELECT TOP 2 product_id FROM dbo.products ORDER BY product_id);

INSERT INTO dbo.orders (order_id, customer_id, order_status, order_purchase_timestamp)
SELECT TOP 1 CONCAT('test2_', order_id), customer_id, 'created', SYSUTCDATETIME()
FROM dbo.orders WHERE order_id NOT LIKE 'test%' ORDER BY order_id;

-- Test E: delete (expected: 0 -> deletes are not captured)
DELETE FROM dbo.orders WHERE order_id LIKE 'test2_%';

--If Condition and failure tests
-- Test: no changes (expected: no copy, no new file)
-- Test: 2 new orders (expected: only orders copied = 2)
INSERT INTO dbo.orders (order_id, customer_id, order_status, order_purchase_timestamp)
SELECT TOP 2 CONCAT('test3_', order_id), customer_id, 'created', SYSUTCDATETIME()
FROM dbo.orders WHERE order_id NOT LIKE 'test%' ORDER BY order_id;
-- Test: broken copy query (expected: pipeline Failed, watermark unchanged)
