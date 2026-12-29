
storage = "rgolist"
bronze = f"abfss://bronze@{storage}.dfs.core.windows.net"
silver = f"abfss://silver@{storage}.dfs.core.windows.net"
# 1. List all folders in bronze
display(dbutils.fs.ls(f"{bronze}/"))

# 2. Read the full-load orders written by ADF
orders_full = spark.read.parquet(f"{bronze}/olist_sql/orders")
print("Full load rows:", orders_full.count())
display(orders_full.limit(5))

# 3. Read the incremental files
orders_incr = spark.read.parquet(f"{bronze}/olist_sql_incr/orders/")
print("Incremental rows:", orders_incr.count())

# 4. Write test to silver, read it back, then clean up
test_path = f"{silver}/_test/write_check"
spark.range(5).write.mode("overwrite").format("delta").save(test_path)
print("Read back:", spark.read.format("delta").load(test_path).count())
dbutils.fs.rm(f"{silver}/_test", True)