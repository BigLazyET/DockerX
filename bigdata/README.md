# BigData 本地实验

用 Jupyter 运行 Spark，把三笔合成订单写成 Parquet，再用 Hive 查询明细和合计。Compose 提供 Hive 4.2.1 和 JupyterLab / PySpark，验收用的数据由脚本生成。

## 启动

在 DockerX 仓库根目录运行以下命令。

```sh
cd BigData
mkdir -p warehouse metastore jars spark-events
chmod a+w warehouse metastore jobs spark-events
if [ ! -f .env ]; then
  (umask 077; printf 'JUPYTER_TOKEN=%s\n' "$(openssl rand -hex 24)" > .env)
fi
docker compose up -d
docker compose ps
```

上述命令创建独立的实验目录，并给容器内的普通用户开放写权限。Hive 首次启动会在 `metastore/metastore_db/` 初始化 Derby，Spark 需要写入 `warehouse/`。若从原实验切换，先在原 Compose 目录执行 `docker compose down`，释放 `hive4`、`spark-jupyter` 的容器名和端口。DockerX 这份配置使用自己的数据目录。等 Hive 准备好后再连接，可用 `docker compose logs --tail=50 hive4` 查看启动日志。

| 入口 | 地址 |
| --- | --- |
| JupyterLab | [http://127.0.0.1:8888/lab](http://127.0.0.1:8888/lab)，用本目录 `.env` 的 `JUPYTER_TOKEN` 登录 |
| Hive JDBC | `jdbc:hive2://127.0.0.1:10000/default`，用户名 `hive`，密码留空 |
| Hive Web UI | [http://127.0.0.1:10002](http://127.0.0.1:10002) |
| Spark UI | [http://127.0.0.1:4040](http://127.0.0.1:4040)，Spark 应用运行期间可打开 |

Compose 保留了源配置的 Hive 端口映射，默认发布到所有主机接口。只在本机使用时，可以在启动前将 Hive 的两条映射改为 `127.0.0.1:10000:10000` 和 `127.0.0.1:10002:10002`。令牌保存在本地 `.env`。

## 1. 用 Jupyter 写出 Parquet

进入 JupyterLab，在文件列表所在目录新建 Python 3 笔记本。运行以下单元格。

```python
%run smoke_test.py
```

脚本会核对读回的字段和订单，然后打印形如 `/opt/hive/data/warehouse/dockerx_orders_batches/…` 的路径。Spark 和 Hive 容器使用不同路径访问同一个主机 `warehouse/` 目录。[Spark 测试脚本](jobs/smoke_test.py)

## 2. 用 Hive 查询

在主机的 `BigData/` 目录运行下列命令，把 `batch_path` 的值换成 Jupyter 打印出的完整路径。

```sh
batch_path='/opt/hive/data/warehouse/dockerx_orders_batches/替换为实际批次名'
docker compose exec hive4 beeline \
  -u jdbc:hive2://localhost:10000/default -n hive \
  --hivevar "batch_path=$batch_path" -e "$(cat smoke_test.sql)"
```

应看到 `dt=2026-12-01` 分区、订单 101、102、103，以及 **上海 2 笔共 40 元、北京 1 笔共 20 元**。也可以在 DBeaver 中打开 SQL 文件，把两处 `${hivevar:batch_path}` 换成打印出的路径，再执行。重跑时 Python 会生成新批次，SQL 会把实验分区切到新路径，合计应保持一致。[Hive 测试脚本](smoke_test.sql)

## 停止

```sh
docker compose down
```

`warehouse/` 保留 Parquet 批次，`metastore/metastore_db/` 保留 Hive 表和分区。Compose 启动的两个服务可以在下次练习时再开启。
