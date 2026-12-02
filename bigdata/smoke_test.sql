CREATE EXTERNAL TABLE IF NOT EXISTS dockerx_orders_smoke (
  id BIGINT, city STRING, amount INT
)
PARTITIONED BY (dt STRING)
STORED AS PARQUET
LOCATION '/opt/hive/data/warehouse/dockerx_orders_smoke';

-- 首次登记分区，重跑时将这个分区指向新批次。
ALTER TABLE dockerx_orders_smoke ADD IF NOT EXISTS
  PARTITION (dt='2026-12-01') LOCATION '${hivevar:batch_path}';
ALTER TABLE dockerx_orders_smoke PARTITION (dt='2026-12-01')
  SET LOCATION '${hivevar:batch_path}';

SHOW PARTITIONS dockerx_orders_smoke;

SELECT id, city, amount
FROM dockerx_orders_smoke
WHERE dt = '2026-12-01'
ORDER BY id;

SELECT city, COUNT(*) AS order_count, SUM(amount) AS total
FROM dockerx_orders_smoke
WHERE dt = '2026-12-01'
GROUP BY city
ORDER BY city;
