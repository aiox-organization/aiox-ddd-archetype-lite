# environment: local MySQL and Redis

English | [简体中文](README.zh-CN.md)

This directory starts the middleware the app needs for local development, MySQL and Redis plus two optional admin UIs, with Docker Compose.

```text
docs/dev-ops/environment
├── docker-compose.yml     # The stack (the header comments are a short reference)
├── .env.example           # Project name, database account and passwords; copy to .env (.env is not committed)
├── sql/                   # MySQL first-run scripts, run in file-name order
│   ├── 01_schema.sql      # The app's tables (the app has no schema scripts of its own)
│   └── 02_demo-data.sql   # Sample data used by ApiTest and local development
└── redis/
    ├── redis.conf
    └── users.acl          # Optional Redis account; not enabled by default
```

## 1. Prerequisites

- Docker Desktop (or Docker Engine) with Docker Compose v2, i.e. the `docker compose` command.
- About 1 GB of free memory for Docker. MySQL is limited to 512 MB and Redis to 256 MB.

## 2. First start

Run all of the following from `docs/dev-ops/environment`.

```shell
test -f .env || cp .env.example .env
docker compose up -d --wait   # Returns once every health check passes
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
| MySQL | 8.4.13 | `127.0.0.1:13306` | root, or the app account in `.env` | Data lives in the named volume `mysql-data` |
| Redis | 7.4.12 | `127.0.0.1:6379` | No password | Holds the app's Spring Cache entries. Kept across restarts; lost after `docker compose down` |
| phpMyAdmin *(tools)* | 5.2.3 | http://localhost:8899 | A MySQL account | |
| Redis Commander *(tools)* | 0.9.1 | http://localhost:8081 | See `.env` | |

## 4. Common commands

| Task | Command |
|---|---|
| Start | `docker compose up -d --wait` |
| Start with admin UIs | `docker compose --profile tools up -d --wait` |
| Show status | `docker compose ps -a` |
| Follow logs | `docker compose logs -f mysql` |
| Stop and remove containers (keep data) | `docker compose --profile tools down` |
| Stop and delete all data | `docker compose --profile tools down -v` |
| Open a MySQL shell as the app account | `docker compose exec mysql sh -c 'mysql --default-character-set=utf8mb4 -u"$MYSQL_USER" -p "$MYSQL_DATABASE"'` |
| Open a MySQL shell as root | `docker compose exec mysql mysql --default-character-set=utf8mb4 -uroot -p` |

Include `--profile tools` when stopping. Without it, `docker compose down` leaves the two admin UI containers behind.

## 5. Configuration (.env)

| Variable | Purpose |
|---|---|
| `COMPOSE_PROJECT_NAME` | Project name, used as the prefix for container, volume and network names (e.g. `<project>-mysql-1`, `<project>_my-network`). Make it unique per project so several projects' environments can coexist |
| `COMPOSE_PROFILES` | Set to `tools` to start the admin UIs by default |
| `MYSQL_ROOT_PASSWORD` | MySQL root password, used only for admin work and phpMyAdmin |
| `APP_DB_NAME` | The app's database |
| `APP_DB_USER` / `APP_DB_PASSWORD` | The app's account, limited to `APP_DB_NAME` |
| `REDIS_COMMANDER_USER` / `REDIS_COMMANDER_PASSWORD` | Redis Commander login |

If `.env` is missing, Compose stops with the error `请先复制 .env.example 为 .env` ("copy .env.example to .env first") instead of starting with blank passwords. Passwords must not contain single or double quotes, backslashes or `$`.

**The database settings only apply when the data volume is first created.** After changing `APP_DB_NAME`, `APP_DB_USER`, `APP_DB_PASSWORD` or `MYSQL_ROOT_PASSWORD` for an existing volume, either make the same change inside MySQL yourself, or delete the volume and start again, which deletes all data:

```shell
docker compose --profile tools down -v
docker compose up -d --wait
```

**Keep the app in step with `.env`.** The app's `dev` and `test` profiles default to the values in `.env.example`. If you change them, set the same values as environment variables when running the app (see [section 8](#8-using-the-environment-from-the-app)).

**Changing the tables or sample data:** edit the scripts in `sql/`. They only run on a new data volume. To apply a change to an existing one, run the script yourself, for example:

```shell
docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u"$MYSQL_USER" "$MYSQL_DATABASE"' < sql/01_schema.sql
```

**Enabling a Redis password:** mount `redis/users.acl` into the `redis` service at `/usr/local/etc/redis/users.acl`, add `aclfile /usr/local/etc/redis/users.acl` to `redis/redis.conf`, and give Redis Commander the same account. Pass the password to the app in `REDIS_PASSWORD`.

## 6. How the stack runs

- **Health checks and startup order:** phpMyAdmin starts only after MySQL is healthy, and Redis Commander only after Redis is healthy. `up --wait` returns once every service is healthy.
- **Restart policy:** services use `unless-stopped`, so a service you stopped by hand stays stopped when Docker restarts.
- **Logs:** every container's logs rotate at 10 MB × 3 files.
- **Memory:** MySQL is limited to 512 MB and 1 CPU, Redis to 256 MB.
- MySQL stores data in the named volume `<project>_mysql-data`. Changing `COMPOSE_PROJECT_NAME` selects the volume for the new project name. The old volume stays in place and its data is not migrated automatically. `docker compose down` keeps the current volume and `down -v` deletes it.

## 7. FAQ

**A port is already in use?**
Projects share the same host ports. If `13306`, `6379`, `8899` or `8081` is already in use, free the port or change the host port in `docker-compose.yml`. If you change the MySQL or Redis port, set `APP_DB_PORT` or `REDIS_PORT` accordingly when running the app and tests on the host.

**The app reports `Access denied` after I changed `.env`?**
The database account is only created on the first start. See "The database settings only apply when the data volume is first created" in [section 5](#5-configuration-env).

**Chinese text shows as `?????` in the MySQL shell?**
The data is stored correctly; the mysql client in the container defaults to a different character set. Start it with `--default-character-set=utf8mb4`, as in the commands above.

**Upgrading from the old layout?**
The old `docs/dev-ops/docker-compose.yml` used the fixed container names `redis` and `redis-admin`. Remove them once before starting this stack: `docker rm -f redis redis-admin`. The app used to use H2; data in the old `data/h2/` files or the `xfg-frame-archetype-lite-h2` Docker volume is not migrated, so import anything you need into MySQL yourself.

## 8. Using the environment from the app

The Spring configuration is in `<artifactId>-app/src/main/resources/`. The Maven profile chosen at build time (`dev` by default, or `-P test` / `-P prod`) sets the default Spring profile; `--spring.profiles.active=...` overrides it at run time.

| Spring profile | Connects to | Defaults |
|---|---|---|
| `dev`, `test` | MySQL at `127.0.0.1:13306`, Redis at `127.0.0.1:6379` | Database and account from `.env.example` |
| `prod` | Whatever the environment variables say | None: every connection setting must be set |

Every profile reads these environment variables, which override the defaults:

| Variable | `dev` / `test` default |
|---|---|
| `APP_DB_HOST` | `127.0.0.1` |
| `APP_DB_PORT` | `13306` |
| `APP_DB_NAME` | The `APP_DB_NAME` in `.env.example` |
| `APP_DB_USER` / `APP_DB_PASSWORD` | The values in `.env.example` |
| `REDIS_HOST` | `127.0.0.1` (`prod` has no default) |
| `REDIS_PORT` | `6379` |
| `REDIS_PASSWORD` | None |

**Running tests:** `ApiTest` reads the sample data and `RedisCacheTest` writes to Redis, so both need this environment. Tests are skipped by default, so `mvn clean verify` works without Docker. With the environment running:

```shell
mvn verify -DskipTests=false
```

**Running the app as a container**

The scripts in `docs/dev-ops/app` use the `prod` profile, read the database account from this directory's `.env`, and join this stack's Docker network. The app connects to `mysql:3306` and `redis:6379`.

Start the environment, run `mvn clean package` in the project root, then run `sh build.sh` in `<artifactId>-app`. The script builds `aixo/<artifactId>-app:<version>`. Both `start.sh` and the Compose service `app` use that local image. From `docs/dev-ops/app`, choose one of the following commands. Replace `<artifactId>` with the root project's artifact ID.

```shell
sh start.sh
docker compose -p <artifactId>-app --env-file ../environment/.env -f docker-compose-1.0.yml up -d app
```

`docker-compose-1.0.yml` names the network `<COMPOSE_PROJECT_NAME>_my-network` explicitly. If you change `COMPOSE_PROJECT_NAME` in `.env`, change the network name there too.
