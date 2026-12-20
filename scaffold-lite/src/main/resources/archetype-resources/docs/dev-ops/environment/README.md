# environment: local MySQL and Redis

English | [简体中文](README.zh-CN.md)

This directory starts the middleware the app needs for local development, MySQL and Redis plus two optional admin UIs, with Docker Compose.

```text
docs/dev-ops/environment
├── docker-compose.yml     # The stack (the header comments are a short reference)
├── .env.example           # Template with blank passwords
├── InitEnv.java           # Create a local .env once without overwriting it
├── sql/                   # MySQL first-run scripts, run in file-name order
│   ├── 01_schema.sql      # The app's tables (the app has no schema scripts of its own)
│   └── 02_demo-data.sql   # Sample data used by ApiTest and local development
└── redis/
    ├── redis.conf         # Bind address, port, memory, eviction policy and ACL file
    ├── start.sh           # Render the ACL inside the container and start Redis
    └── users.acl          # Rules with placeholders for password hashes
```

## 1. Prerequisites

- Docker Desktop or Docker Engine, Compose with `docker compose up --wait` support, and the project’s JDK 25. On Windows, use Git Bash for shell scripts.
- About 1 GB of free memory for Docker. MySQL is limited to 512 MB and Redis to 256 MB.

## 2. First start

Run these commands from `docs/dev-ops/environment`. `java InitEnv.java` generates separate random passwords from `.env.example`. It preserves an existing `.env`. For an older installation, first check the [upgrade steps](#5-configuration-env).

```shell
java InitEnv.java
docker compose up -d --wait
```

On the first start, MySQL:

1. creates the database named by `APP_DB_NAME`, and the account `APP_DB_USER`, which can only access that database;
2. runs the scripts in `sql/` in that database: first the tables, then the sample data.

To include the admin UIs, add the `tools` profile:

```shell
docker compose --profile tools up -d --wait
```

Or set `COMPOSE_PROFILES=tools` in `.env`, and every command will include them.

## 3. Services

Every port is bound to `127.0.0.1`, so other machines on your network can't reach them.

| Service | Image version | Local address | Login | Notes |
|---|---|---|---|---|
| MySQL | 8.4.13.1 | `127.0.0.1:13306` | root or the application account in `.env` | Data lives in the named volume `mysql-data` |
| Redis | 7.4.12 | `127.0.0.1:6379` | `app` and `REDIS_PASSWORD` | Stores Spring Cache entries. After `down`, a new container does not automatically reuse the anonymous volume |
| phpMyAdmin *(tools)* | 5.2.3 | http://localhost:8899 | A MySQL account | |
| Redis Commander *(tools)* | 0.9.1 | http://localhost:8081 | `REDIS_COMMANDER_USER` and `REDIS_COMMANDER_PASSWORD` | Connects to Redis as `commander` |

## 4. Common commands

| Task | Command |
|---|---|
| Start | `docker compose up -d --wait` |
| Start with admin UIs | `docker compose --profile tools up -d --wait` |
| Show status | `docker compose ps -a` |
| Follow logs | `docker compose logs -f mysql` |
| Remove containers and keep the MySQL volume | `docker compose --profile tools down` |
| Remove containers and volumes, **deleting the MySQL data** | `docker compose --profile tools down -v` |
| Open a MySQL shell as the app account | `docker compose exec mysql sh -c 'mysql --default-character-set=utf8mb4 -u"$MYSQL_USER" -p "$MYSQL_DATABASE"'` |
| Open a MySQL shell as root | `docker compose exec mysql mysql --default-character-set=utf8mb4 -uroot -p` |
| Verify Redis authentication and expect PONG | `docker compose exec redis sh -c 'REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli --user app ping'` |

If the application container is attached to the shared network, first use the application command in section 8 with `down` from `docs/dev-ops/app` to remove it. Include `--profile tools` to stop the admin UIs with the environment.

## 5. Configuration (.env)

| Variable | Purpose |
|---|---|
| `COMPOSE_PROJECT_NAME` | Project name, used as the prefix for container, volume and network names (e.g. `<project>-mysql-1`, `<project>_my-network`). Make it unique per project so several projects' environments can coexist |
| `COMPOSE_PROFILES` | Set to `tools` to start the admin UIs by default |
| `MYSQL_ROOT_PASSWORD` | MySQL root password, used only for admin work and phpMyAdmin |
| `APP_DB_NAME` | The app's database |
| `APP_DB_USER` / `APP_DB_PASSWORD` | The app's account, limited to `APP_DB_NAME` |
| `REDIS_PASSWORD` | Redis password for `app`, used by the application and the Redis health check |
| `REDIS_ADMIN_PASSWORD` | Redis password for `commander`, used by Redis Commander |
| `REDIS_COMMANDER_USER` / `REDIS_COMMANDER_PASSWORD` | Web login for Redis Commander |
| `APP_DB_PORT` / `REDIS_PORT` | Host ports for MySQL and Redis, defaulting to 13306 and 6379 |
| `APP_PORT` | Host port for the app container, defaulting to 8091. The container listens on 8091 |
| `ENV_NETWORK` | Existing network for the app. If you rename the environment project, set this to the new `<project>_my-network` |

Alternatively, copy `.env.example` to `.env` and fill in all passwords. Use distinct random alphanumeric values so Compose and Spring interpret them consistently. Empty passwords fail Compose validation. Use `docker compose --profile tools config --quiet` to validate without printing resolved secrets. Keep `.env` private and out of Git.

**Upgrading an existing environment**

1. Keep the existing `.env`, project name and MySQL volume. Add `REDIS_PASSWORD` and `REDIS_ADMIN_PASSWORD` and set a separate web login password in `REDIS_COMMANDER_PASSWORD`.
2. If your MySQL accounts still use the old sample passwords, change them in MySQL and update `.env` to match. Check the host part of each root account. The MySQL image creates the database and users only when initializing a new data directory. Editing the file alone cannot change an existing account.
3. Apply the changes with `docker compose --profile tools up -d --wait`. If the old app used `docker run`, verify the old container identity, save its logs and remove that specific container before reusing its name. Rebuild the app JAR and image and follow section 8.

**Changing tables**

Existing volumes do not rerun initialization scripts. `01_schema.sql` uses `IF NOT EXISTS`, so it skips existing tables. Use a targeted `ALTER TABLE` to change their definitions or comments. Replaying the sample inserts can cause duplicate keys.

**Redis access**

`redis/start.sh` computes password hashes inside the container and writes `/tmp/users.acl` with private permissions. The unauthenticated default account is disabled. The app user can read and write cache data. Redis Commander can also inspect server status. After editing the ACL template or `redis.conf`, run `docker compose restart redis`. After changing passwords, use `up -d --wait` for the affected services and restart any host Java processes.

## 6. How the stack runs

- **Startup order**. phpMyAdmin waits for MySQL and Redis Commander waits for Redis. `--wait` requires health checks to pass when present and other services to be running.
- **Restart policy:** services use `unless-stopped`, so a service you stopped by hand stays stopped when Docker restarts.
- **Logs:** every container's logs rotate at 10 MB × 3 files.
- **Memory**. MySQL has a limit of 512 MiB and one CPU. Redis has a 256 MiB container limit and a 192 MiB `maxmemory` setting. `volatile-lru` evicts less recently used keys that have a TTL. Writes can fail at the limit if no keys have a TTL.
- MySQL stores data in the named volume `<project>_mysql-data`. Changing `COMPOSE_PROJECT_NAME` selects the volume for the new project name. The old volume stays in place and its data is not migrated automatically. `docker compose down` keeps the current volume and `down -v` deletes it.

## 7. FAQ

**A port is already in use?**
Adjust `APP_DB_PORT`, `REDIS_PORT` or `APP_PORT` in `.env` to change the host ports for the database, cache or app container. Edit `ports` in `docker-compose.yml` for the admin UIs. Container traffic still uses `mysql:3306` and `redis:6379`.

**The app reports `Access denied` after I changed `.env`?**
Check that the accounts in MySQL, `.env` and any overriding environment variables agree. For existing volumes, update the accounts in MySQL as described in [section 5](#5-configuration-env).

**Chinese text shows as `?????` in the MySQL shell?**
Try `--default-character-set=utf8mb4` first. If comments were already stored with the wrong encoding, update the comments in MySQL. Both initialization scripts use `SET NAMES utf8mb4`.

**Upgrading from the old layout?**
The old `docs/dev-ops/docker-compose.yml` used the fixed container names `redis` and `redis-admin`. Remove them once before starting this stack: `docker rm -f redis redis-admin`. H2 data in `data/h2/` or the old Docker volume does not migrate automatically. Import any data you need into MySQL.

## 8. Using the environment from the app

The Spring configuration is in `<artifactId>-app/src/main/resources/`. The Maven profile chosen at build time (`dev` by default, or `-P test` / `-P prod`) sets the default Spring profile; `--spring.profiles.active=...` overrides it at run time.

When launched in the project root or app module, `dev` and `test` automatically import `docs/dev-ops/environment/.env`. Environment variables take precedence. Set connection variables explicitly if you use another working directory. The `prod` profile does not automatically import the local file.

| Variable | `dev` / `test` | `prod` |
|---|---|---|
| `APP_DB_HOST` / `APP_DB_PORT` | Default to `127.0.0.1:13306` | Host required, port defaults to `3306` |
| `APP_DB_NAME` / `APP_DB_USER` | Defaults match the template | Required |
| `APP_DB_PASSWORD` | Read from local settings | Required |
| `REDIS_HOST` / `REDIS_PORT` | Default to `127.0.0.1:6379` | Host required, port defaults to `6379` |
| `REDIS_USERNAME` / `REDIS_PASSWORD` | User defaults to `app`, password comes from local settings | User defaults to `app`, password required |

**Running tests:** `ApiTest` reads the sample data and `RedisCacheTest` writes to Redis, so both need this environment. Tests are skipped by default, so `mvn clean verify` works without Docker. With the environment running:

```shell
mvn verify -DskipTests=false
```

**Running the app as a container**

The scripts in `docs/dev-ops/app` use the `prod` profile, read the database account from this directory's `.env`, and join this stack's Docker network. The app connects to `mysql:3306` and `redis:6379`.

Run `mvn clean package` in the root, then `sh build.sh` in `<artifactId>-app`. From `docs/dev-ops/app`, use `sh start.sh` and `sh stop.sh`. Both scripts use `docker-compose-1.0.yml`. To start the same app directly, substitute the root artifact ID in the following command.

```shell
docker compose -p <artifactId>-app --env-file ../environment/.env -f docker-compose-1.0.yml up -d --wait --wait-timeout 90 app
```

Replace `up` and all arguments after it with `down` to remove the app container and detach it from the shared network. `start.sh` waits up to 90 seconds and returns a nonzero status on failure. The probe checks port 8091 in the container. Use the integration tests above to verify database and cache access. The app publishes only on `127.0.0.1`, restarts on process failure and writes file logs under `docs/dev-ops/app/log/`.
