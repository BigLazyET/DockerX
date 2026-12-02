from importlib.util import find_spec
import os
from pathlib import Path
import sys
from uuid import uuid4

# 普通 Jupyter 内核可能需要手动加载镜像里的 PySpark。
if find_spec("pyspark") is None:
    spark_libs = Path(os.environ["SPARK_HOME"]) / "python" / "lib"
    sys.path[:0] = [
        str(spark_libs / "pyspark.zip"),
        str(next(spark_libs.glob("py4j-*-src.zip"))),
    ]

from pyspark.sql import SparkSession

spark = SparkSession.builder.master("local[2]").appName("dockerx-bigdata-smoke").getOrCreate()
orders = [(101, "上海", 30), (102, "北京", 20), (103, "上海", 10)]
batch = f"dockerx_orders_batches/{uuid4().hex}"
spark_path = f"/home/jovyan/warehouse/{batch}"

df = spark.createDataFrame(orders, "id BIGINT, city STRING, amount INT")
df.write.mode("errorifexists").parquet(spark_path)

saved = spark.read.parquet(spark_path)
assert saved.schema.simpleString() == "struct<id:bigint,city:string,amount:int>"
assert sorted(tuple(row) for row in saved.collect()) == orders
print(f"/opt/hive/data/warehouse/{batch}")
