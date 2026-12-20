# environment：本地 MySQL 与 Redis

[English](README.md) | 简体中文

本目录用 Docker Compose 启动本地开发所需的中间件：MySQL、Redis，以及两个可选的管理界面。

```text
docs/dev-ops/environment
├── docker-compose.yml     # 中间件编排（文件头部注释是简要说明）
├── .env.example           # 无密码值的配置模板
├── InitEnv.java           # 用 JDK 创建本机 .env，不覆盖已有文件
├── sql/                   # MySQL 首次启动时按文件名顺序执行
│   ├── 01_schema.sql      # 应用的表结构（app 模块不再自带建表脚本）
│   └── 02_demo-data.sql   # ApiTest 和本地开发使用的示例数据
└── redis/
    ├── redis.conf         # 监听地址、内存、淘汰策略与 ACL 文件路径
    ├── start.sh           # 在容器内生成 ACL 并启动 Redis
    └── users.acl          # ACL 规则模板，只含密码摘要占位符
```

## 一、准备

- Docker Desktop 或 Docker Engine，支持 `docker compose up --wait` 的 Compose，以及项目使用的 JDK 25。Windows 上运行 `.sh` 脚本可用 Git Bash。
- 为 Docker 预留约 1 GB 内存。MySQL 上限 512 MB，Redis 上限 256 MB。

## 二、首次启动

以下命令在 `docs/dev-ops/environment` 中执行。首次启动前，`java InitEnv.java` 根据 `.env.example` 生成独立随机密码。已有 `.env` 时不会覆盖，请先核对[升级说明](#五配置env)。

```shell
java InitEnv.java
docker compose up -d --wait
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
| MySQL | 8.4.13.1 | `127.0.0.1:13306` | root 或 `.env` 中的应用账号 | 数据保存在命名卷 `mysql-data` |
| Redis | 7.4.12 | `127.0.0.1:6379` | `app` 和 `REDIS_PASSWORD` | 供 Spring Cache 使用。`down` 后新容器不会自动复用原匿名卷 |
| phpMyAdmin *(tools)* | 5.2.3 | http://localhost:8899 | MySQL 账号 | |
| Redis Commander *(tools)* | 0.9.1 | http://localhost:8081 | `REDIS_COMMANDER_USER` 和 `REDIS_COMMANDER_PASSWORD` | 通过独立的 `commander` 用户连接 Redis |

## 四、常用命令

| 操作 | 命令 |
|---|---|
| 启动 | `docker compose up -d --wait` |
| 启动并包含管理界面 | `docker compose --profile tools up -d --wait` |
| 查看状态 | `docker compose ps -a` |
| 查看日志 | `docker compose logs -f mysql` |
| 停止并删除容器，保留 MySQL 命名卷 | `docker compose --profile tools down` |
| 删除容器和关联数据卷，**清空 MySQL 数据** | `docker compose --profile tools down -v` |
| 以应用账号进入 MySQL | `docker compose exec mysql sh -c 'mysql --default-character-set=utf8mb4 -u"$MYSQL_USER" -p "$MYSQL_DATABASE"'` |
| 以 root 进入 MySQL | `docker compose exec mysql mysql --default-character-set=utf8mb4 -uroot -p` |
| 验证 Redis 登录，预期返回 PONG | `docker compose exec redis sh -c 'REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli --user app ping'` |

如果应用容器还连接着共享网络，先在 `docs/dev-ops/app` 目录用下方应用命令的 `down` 形式移除应用容器，再关闭中间件。启用管理界面时，停止环境也要带上 `--profile tools`。

## 五、配置（.env）

| 变量 | 作用 |
|---|---|
| `COMPOSE_PROJECT_NAME` | 项目名，作为容器、数据卷和网络名的前缀（如 `<项目名>-mysql-1`、`<项目名>_my-network`）。每个工程应唯一，多个工程的环境才能同时存在 |
| `COMPOSE_PROFILES` | 设为 `tools` 时默认启动管理界面 |
| `MYSQL_ROOT_PASSWORD` | MySQL root 密码，仅用于管理和 phpMyAdmin |
| `APP_DB_NAME` | 应用的库名 |
| `APP_DB_USER` / `APP_DB_PASSWORD` | 应用账号，只能访问 `APP_DB_NAME` |
| `REDIS_PASSWORD` | Redis 的 `app` 账号密码，应用和 Redis 健康检查使用 |
| `REDIS_ADMIN_PASSWORD` | Redis 的 `commander` 账号密码，供管理工具连接 Redis |
| `REDIS_COMMANDER_USER` / `REDIS_COMMANDER_PASSWORD` | 管理网页登录账号与密码 |
| `APP_DB_PORT` / `REDIS_PORT` | 本机访问中间件的端口，默认 13306 和 6379 |
| `APP_PORT` | 应用容器发布到本机的端口，默认 8091，容器内固定为 8091 |
| `ENV_NETWORK` | 应用容器要加入的现有网络。更改环境项目名时，填入新的 `<项目名>_my-network` |

也可手工复制 `.env.example` 为 `.env` 并填写所有密码。建议使用不同的随机字母数字串，避免 Compose 与 Spring 对特殊字符的解析差异。密码为空时 Compose 会拒绝启动。检查配置可用 `docker compose --profile tools config --quiet`，不带 `--quiet` 会输出解析后的凭据。不要提交或分享 `.env`。

**从旧版升级**

1. 保留原有 `.env`、项目名和 MySQL 数据卷。为旧文件补充 `REDIS_PASSWORD` 和 `REDIS_ADMIN_PASSWORD`，为网页设置单独的 `REDIS_COMMANDER_PASSWORD`。
2. 对于仍使用旧示例密码的 MySQL 账号，先在数据库中修改对应用户的密码，再同步更新 `.env`。注意 root 可能有不同的 Host 记录。库名、账号和密码只在数据目录首次初始化时自动创建，单独改文件不会更新数据库中的账号。
3. 运行 `docker compose --profile tools up -d --wait` 应用配置。若原先的应用容器由 `docker run` 创建，先确认其身份并保存容器内的日志，再移除旧的同名应用容器。重新打包、构建应用镜像，按第八节启动应用。

**更新表结构**

已有数据卷不会自动重跑初始化脚本。`01_schema.sql` 使用 `IF NOT EXISTS`，不能更新已有列的注释。请为已有表编写相应的 `ALTER TABLE`，不要重复导入含显式主键的示例数据。

**Redis 权限**

`redis/start.sh` 使用容器内的密码计算摘要，生成仅 Redis 用户可读的 `/tmp/users.acl`。未认证的默认账号已禁用。应用可读写缓存，管理工具额外拥有查看服务状态的权限。修改 ACL 模板或 `redis.conf` 后，执行 `docker compose restart redis` 重新加载。修改密码后要通过 `up -d --wait` 更新相关容器，并重启本机 Java 进程。

## 六、运行机制

- **健康检查与启动顺序**　phpMyAdmin 等待 MySQL，Redis Commander 等待 Redis。`--wait` 对有健康检查的服务等待检查通过，对其他服务等待容器运行。
- **重启策略：** 服务使用 `unless-stopped`，手动停止的服务在 Docker 重启后保持停止。
- **日志：** 所有容器日志按 10 MB × 3 个文件轮转。
- **内存**　MySQL 上限为 512 MiB 和 1 个 CPU。Redis 容器上限为 256 MiB，`maxmemory` 为 192 MiB。`volatile-lru` 优先淘汰较久未使用的带过期时间的键。如果所有键都没有过期时间，内存达到上限时写入可能失败。
- MySQL 数据保存在命名卷 `<项目名>_mysql-data` 中。更改 `COMPOSE_PROJECT_NAME` 后，Compose 会使用新项目名对应的卷。旧卷会保留，数据不会自动迁移。`docker compose down` 会保留当前卷，`down -v` 会删除当前卷。

## 七、常见问题

**端口被占用？**
MySQL、Redis 和容器应用可以分别在 `.env` 中修改 `APP_DB_PORT`、`REDIS_PORT`、`APP_PORT`。管理界面端口在 `docker-compose.yml` 的 `ports` 中调整。容器间仍使用 `mysql:3306`、`redis:6379`。

**修改 `.env` 后应用报 `Access denied`？**
检查现有 MySQL 账号、`.env` 及系统环境变量是否一致。旧数据卷上的账号需要在数据库中修改，见[第五节](#五配置env)。

**MySQL 命令行中的中文显示为 `?????`？**
先给 mysql 客户端加 `--default-character-set=utf8mb4`。如果表注释已经被错误编码写入，需要重新设置注释。两个初始化脚本都声明了 `SET NAMES utf8mb4`。

**从旧版环境升级？**
旧的 `docs/dev-ops/docker-compose.yml` 使用固定容器名 `redis` 和 `redis-admin`，启动本环境前先删除一次：`docker rm -f redis redis-admin`。旧版 H2 存放在 `data/h2/` 目录或 Docker 数据卷中的数据不会自动迁移，需要的数据请自行导入 MySQL。

## 八、在应用中使用本环境

Spring 配置位于 `<artifactId>-app/src/main/resources/`。构建时选择的 Maven profile（默认 `dev`，或 `-P test`、`-P prod`）决定默认的 Spring profile，运行时可用 `--spring.profiles.active=...` 覆盖。

从工程根目录或 app 模块目录运行时，`dev`、`test` 自动读取 `docs/dev-ops/environment/.env`。系统环境变量优先。其他工作目录需自行传入连接参数。`prod` 不自动导入本地文件。

| 变量 | `dev` / `test` | `prod` |
|---|---|---|
| `APP_DB_HOST` / `APP_DB_PORT` | 默认 `127.0.0.1:13306` | 主机必填，端口默认 `3306` |
| `APP_DB_NAME` / `APP_DB_USER` | 默认值与模板中的库名和用户一致 | 必填 |
| `APP_DB_PASSWORD` | 从本地配置读取 | 必填 |
| `REDIS_HOST` / `REDIS_PORT` | 默认 `127.0.0.1:6379` | 主机必填，端口默认 `6379` |
| `REDIS_USERNAME` / `REDIS_PASSWORD` | 用户默认 `app`，密码从本地配置读取 | 用户默认 `app`，密码必填 |

**运行测试：** `ApiTest` 读取示例数据，`RedisCacheTest` 读写 Redis，都需要本环境。测试默认跳过，所以 `mvn clean verify` 不依赖 Docker。环境启动后执行：

```shell
mvn verify -DskipTests=false
```

**以容器运行应用**

`docs/dev-ops/app` 中的脚本使用 `prod` 配置，从本目录的 `.env` 读取数据库账号，并加入本环境的 Docker 网络。应用通过 `mysql:3306` 访问 MySQL，通过 `redis:6379` 访问 Redis。

在工程根目录执行 `mvn clean package`，进入 `<artifactId>-app` 运行 `sh build.sh` 构建镜像。然后在 `docs/dev-ops/app` 中用 `sh start.sh` 启动，`sh stop.sh` 停止。两个脚本共用 `docker-compose-1.0.yml`。下面是等价的启动命令，需将 `<artifactId>` 替换为根工程名称。

```shell
docker compose -p <artifactId>-app --env-file ../environment/.env -f docker-compose-1.0.yml up -d --wait --wait-timeout 90 app
```

把 `up` 和其后的参数换成 `down` 可以移除应用容器并断开共享网络。`start.sh` 最多等待 90 秒，启动失败时返回非零状态。探活检查容器内的 8091 端口，数据库和缓存连接可通过上面的集成测试验证。应用只发布到 `127.0.0.1`，进程异常退出会重启，文件日志保存在 `docs/dev-ops/app/log/`。
