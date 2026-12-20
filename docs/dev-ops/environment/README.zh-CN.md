# environment：本地 MySQL 与 Redis

[English](README.md) | 简体中文

本目录用 Docker Compose 启动本地开发所需的中间件：MySQL、Redis，以及两个可选的管理界面。

```text
docs/dev-ops/environment
├── docker-compose.yml     # 中间件编排（文件头部注释是简要说明）
├── .env.example           # 项目名、数据库账号和密码；复制为 .env（.env 不提交）
├── sql/                   # MySQL 首次启动时按文件名顺序执行
│   ├── 01_schema.sql      # 应用的表结构（app 模块不再自带建表脚本）
│   └── 02_demo-data.sql   # ApiTest 和本地开发使用的示例数据
└── redis/
    ├── redis.conf
    └── users.acl          # 可选的 Redis 账号，默认未启用
```

## 一、准备

- Docker Desktop（或 Docker Engine），以及 Docker Compose v2，即 `docker compose` 命令。
- 为 Docker 预留约 1 GB 内存。MySQL 上限 512 MB，Redis 上限 256 MB。

## 二、首次启动

以下命令都在 `docs/dev-ops/environment` 中执行。

```shell
test -f .env || cp .env.example .env
docker compose up -d --wait   # 等所有健康检查通过后返回
```

首次启动时 MySQL 会自动：

1. 创建 `APP_DB_NAME` 指定的库，以及只能访问该库的账号 `APP_DB_USER`；
2. 在该库中执行 `sql/` 下的脚本：先建表，再导入示例数据。

需要管理界面时加上 `tools` profile：

```shell
docker compose --profile tools up -d --wait
```

也可以在 `.env` 中设置 `COMPOSE_PROFILES=tools`，之后每条命令都会包含管理界面。

## 三、服务一览

所有端口只绑定 `127.0.0.1`，局域网内其他机器无法访问。

| 服务 | 镜像版本 | 本机地址 | 账号 | 说明 |
|---|---|---|---|---|
| MySQL | 8.4.13 | `127.0.0.1:13306` | root，或 `.env` 中的应用账号 | 数据保存在命名卷 `mysql-data` |
| Redis | 7.4.12 | `127.0.0.1:6379` | 无密码 | 保存应用的 Spring Cache 数据。重启后保留，`docker compose down` 后丢失 |
| phpMyAdmin *(tools)* | 5.2.3 | http://localhost:8899 | MySQL 账号 | |
| Redis Commander *(tools)* | 0.9.1 | http://localhost:8081 | 见 `.env` | |

## 四、常用命令

| 操作 | 命令 |
|---|---|
| 启动 | `docker compose up -d --wait` |
| 启动并包含管理界面 | `docker compose --profile tools up -d --wait` |
| 查看状态 | `docker compose ps -a` |
| 查看日志 | `docker compose logs -f mysql` |
| 停止并删除容器（保留数据） | `docker compose --profile tools down` |
| 停止并删除全部数据 | `docker compose --profile tools down -v` |
| 以应用账号进入 MySQL | `docker compose exec mysql sh -c 'mysql --default-character-set=utf8mb4 -u"$MYSQL_USER" -p "$MYSQL_DATABASE"'` |
| 以 root 进入 MySQL | `docker compose exec mysql mysql --default-character-set=utf8mb4 -uroot -p` |

停止时要带上 `--profile tools`，否则 `docker compose down` 会留下两个管理界面容器。

## 五、配置（.env）

| 变量 | 作用 |
|---|---|
| `COMPOSE_PROJECT_NAME` | 项目名，作为容器、数据卷和网络名的前缀（如 `<项目名>-mysql-1`、`<项目名>_my-network`）。每个工程应唯一，多个工程的环境才能同时存在 |
| `COMPOSE_PROFILES` | 设为 `tools` 时默认启动管理界面 |
| `MYSQL_ROOT_PASSWORD` | MySQL root 密码，仅用于管理和 phpMyAdmin |
| `APP_DB_NAME` | 应用的库名 |
| `APP_DB_USER` / `APP_DB_PASSWORD` | 应用账号，只能访问 `APP_DB_NAME` |
| `REDIS_COMMANDER_USER` / `REDIS_COMMANDER_PASSWORD` | Redis Commander 登录账号 |

缺少 `.env` 时，Compose 会报错 `请先复制 .env.example 为 .env` 并停止，不会以空密码启动。密码中不要包含单引号、双引号、反斜杠或 `$`。

**数据库配置只在首次创建数据卷时生效。** 已有数据卷时修改了 `APP_DB_NAME`、`APP_DB_USER`、`APP_DB_PASSWORD` 或 `MYSQL_ROOT_PASSWORD`，需要在 MySQL 中自行做同样的修改，或者删除数据卷后重新初始化（会清空全部数据）：

```shell
docker compose --profile tools down -v
docker compose up -d --wait
```

**应用配置要与 `.env` 保持一致。** 应用的 `dev`、`test` 配置默认使用 `.env.example` 中的值。修改后，运行应用时需通过环境变量传入相同的值（见[第八节](#八在应用中使用本环境)）。

**修改表结构或示例数据：** 编辑 `sql/` 下的脚本。脚本只在新数据卷上执行，已有数据卷需要手动执行，例如：

```shell
docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u"$MYSQL_USER" "$MYSQL_DATABASE"' < sql/01_schema.sql
```

**启用 Redis 密码：** 把 `redis/users.acl` 挂载到 `redis` 服务的 `/usr/local/etc/redis/users.acl`，在 `redis/redis.conf` 中加入 `aclfile /usr/local/etc/redis/users.acl`，并为 Redis Commander 配置相同的账号。应用通过 `REDIS_PASSWORD` 传入密码。

## 六、运行机制

- **健康检查与启动顺序：** phpMyAdmin 等 MySQL 健康后启动，Redis Commander 等 Redis 健康后启动。`up --wait` 在所有服务健康后才返回。
- **重启策略：** 服务使用 `unless-stopped`，手动停止的服务在 Docker 重启后保持停止。
- **日志：** 所有容器日志按 10 MB × 3 个文件轮转。
- **内存：** MySQL 上限 512 MB、1 个 CPU，Redis 上限 256 MB。
- MySQL 数据保存在命名卷 `<项目名>_mysql-data` 中。更改 `COMPOSE_PROJECT_NAME` 后，Compose 会使用新项目名对应的卷。旧卷会保留，数据不会自动迁移。`docker compose down` 会保留当前卷，`down -v` 会删除当前卷。

## 七、常见问题

**端口被占用？**
不同项目仍会共用宿主机的端口。若 `13306`、`6379`、`8899` 或 `8081` 已被占用，请释放对应端口，或修改 `docker-compose.yml` 中的宿主机端口。若改了 MySQL 或 Redis 的端口，在宿主机运行应用和测试时也要设置对应的 `APP_DB_PORT` 或 `REDIS_PORT`。

**修改 `.env` 后应用报 `Access denied`？**
数据库账号只在首次启动时创建，见[第五节](#五配置env)中"数据库配置只在首次创建数据卷时生效"。

**MySQL 命令行中的中文显示为 `?????`？**
数据本身是正确的，只是容器内 mysql 客户端默认使用了其他字符集。按上面的命令加上 `--default-character-set=utf8mb4` 即可。

**从旧版环境升级？**
旧的 `docs/dev-ops/docker-compose.yml` 使用固定容器名 `redis` 和 `redis-admin`，启动本环境前先删除一次：`docker rm -f redis redis-admin`。应用以前使用 H2，原 `data/h2/` 数据库文件和 `xfg-frame-archetype-lite-h2` 数据卷中的数据不会自动迁移，需要的数据请自行导入 MySQL。

## 八、在应用中使用本环境

Spring 配置位于 `<artifactId>-app/src/main/resources/`。构建时选择的 Maven profile（默认 `dev`，或 `-P test`、`-P prod`）决定默认的 Spring profile，运行时可用 `--spring.profiles.active=...` 覆盖。

| Spring profile | 连接地址 | 默认值 |
|---|---|---|
| `dev`、`test` | MySQL `127.0.0.1:13306`，Redis `127.0.0.1:6379` | 库名和账号与 `.env.example` 一致 |
| `prod` | 由环境变量决定 | 无，所有连接信息都必须传入 |

各 profile 都读取以下环境变量，设置后覆盖默认值：

| 变量 | `dev` / `test` 默认值 |
|---|---|
| `APP_DB_HOST` | `127.0.0.1` |
| `APP_DB_PORT` | `13306` |
| `APP_DB_NAME` | `.env.example` 中的 `APP_DB_NAME` |
| `APP_DB_USER` / `APP_DB_PASSWORD` | `.env.example` 中的值 |
| `REDIS_HOST` | `127.0.0.1`（`prod` 无默认值） |
| `REDIS_PORT` | `6379` |
| `REDIS_PASSWORD` | 无 |

**运行测试：** `ApiTest` 读取示例数据，`RedisCacheTest` 读写 Redis，都需要本环境。测试默认跳过，所以 `mvn clean verify` 不依赖 Docker。环境启动后执行：

```shell
mvn verify -DskipTests=false
```

**以容器运行应用**

`docs/dev-ops/app` 中的脚本使用 `prod` 配置，从本目录的 `.env` 读取数据库账号，并加入本环境的 Docker 网络。应用通过 `mysql:3306` 访问 MySQL，通过 `redis:6379` 访问 Redis。

先启动本环境，在工程根目录执行 `mvn clean package`，再到 `<artifactId>-app` 中执行 `sh build.sh` 构建本地镜像 `aixo/<artifactId>-app:<version>`。启动脚本与 Compose 服务 `app` 使用同一镜像。在 `docs/dev-ops/app` 中任选下面一条命令启动应用，执行前将 `<artifactId>` 替换为根工程的名称。

```shell
sh start.sh
docker compose -p <artifactId>-app --env-file ../environment/.env -f docker-compose-1.0.yml up -d app
```

`docker-compose-1.0.yml` 中显式写明了网络名 `<COMPOSE_PROJECT_NAME>_my-network`。修改了 `.env` 中的 `COMPOSE_PROJECT_NAME` 时，需要同步修改该网络名。
