spark.version

df=spark.range(1,11).withColumnRenamed("id","n")
display(df)

from pyspark.sql import functions as F
display(df.withColumn("square", F.pow(F.col("n"), 2)))
