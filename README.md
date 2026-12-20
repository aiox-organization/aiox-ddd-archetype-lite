# aiox-ddd-archetype-lite: lightweight DDD project scaffold

English | [简体中文](README.zh-CN.md)

This repository provides a lightweight Spring Boot project template organised into DDD (domain-driven design) layers. It has two parts:

- **The sample project** has six modules at the repository root. Its parent coordinates are `dev.aiox:aiox-ddd-archetype-lite:1.0-SNAPSHOT` and its Java base package is `dev.aiox`. You can build and run it to develop and test the template.
- **The [Maven archetype](scaffold-lite/README.md)** has the coordinates `dev.aiox:aiox-ddd-archetype-lite:1.0`. One command generates a new project with the same structure.

For the local MySQL and Redis environment, and for running the app as a container, see **[docs/dev-ops/environment/README.md](docs/dev-ops/environment/README.md)**.

## Tech stack

| Area | Choice |
|---|---|
| Foundation | JDK 25, Maven 3.10.x, Spring Boot 4.2 |
| Persistence | MySQL 8.4, MyBatis |
| Cache | Redis 7.4, Spring Data Redis, Spring Cache (`@Cacheable` and friends) |
| Utilities | Guava, Fastjson, Commons Lang 3, JWT (jjwt, java-jwt) |
| Local environment | Docker Compose: MySQL, Redis, phpMyAdmin, Redis Commander |

## Repository layout

```text
aiox-ddd-archetype-lite
├── aiox-ddd-archetype-lite-app               # Startup, configuration, integration test
├── aiox-ddd-archetype-lite-trigger           # Trigger layer: HTTP, MQ listeners, scheduled jobs
├── aiox-ddd-archetype-lite-api               # Public interface definitions (DTOs, standard response)
├── aiox-ddd-archetype-lite-domain            # Domain layer: business logic
├── aiox-ddd-archetype-lite-infrastructure    # Infrastructure layer: database, cache, external calls
├── aiox-ddd-archetype-lite-types             # Shared types: constants, response codes, exceptions
├── docs/dev-ops
│   ├── environment/                          # Local MySQL and Redis; see its README.md
│   └── app/                                  # Running the app as a container
└── scaffold-lite                             # Maven archetype aiox-ddd-archetype-lite
    └── src/main/resources
        ├── META-INF/maven/archetype-metadata.xml   # Archetype descriptor: which files, and whether variables are replaced
        └── archetype-resources/                    # Template files used to generate new projects
```

## Layered architecture

### Module responsibilities

| Module | Responsibility | Contents | Depends on |
|---|---|---|---|
| `app` | Entry point, global configuration, per-environment config files | `Application`, thread-pool and Redis cache config, `application-{dev,test,prod}.yml`, MyBatis mappers, `ApiTest`, `RedisCacheTest` | trigger, infrastructure |
| `trigger` | Receives requests using the API contracts and calls domain services | `http/`, `listener/`, `job/` | api, domain, types |
| `api` | Interfaces and data objects exposed to callers; can be packaged separately for them | `dto/`, `response/Response` | — |
| `domain` | Core business: aggregates, entities, value objects, domain services, plus the **interfaces** for repositories and external adapters | `domain/xxx/{model,service,adapter}` | types |
| `infrastructure` | Implements the interfaces the domain defines: database, cache, external gateways | `dao/EmployeeMapper`, `dao/po`, `adapter/`, `gateway/`, `redis/` | domain |
| `types` | Basic types shared by every layer | `Constants`, `ResponseCode`, `AppException` | — |

### Dependencies

```text
app
├── trigger
│   ├── api
│   ├── domain ──→ types
│   └── types
└── infrastructure ──→ domain
```

- **Dependency inversion**: `domain` only defines the repository and external adapter interfaces; `infrastructure` implements them. The domain layer therefore doesn't depend on MyBatis or any other specific technology, and swapping an implementation doesn't touch business code.
- **Call direction**: `trigger` → `domain` service → repository or adapter interface → `infrastructure` implementation.
- When **adding a business domain**, follow `domain/xxx` for the `model/aggregate`, `model/entity`, `model/valobj` and `service` packages. Put external service interfaces in `adapter/port` and repository interfaces in `adapter/repository`. For a domain that only needs repositories, see `domain/yyy/repository`.
- **Application service layer**: the template has no application/case layer. If a project grows large enough to need orchestration across several domains, add that module after generating the project.

## Quick start (sample project)

1. Check your toolchain: `mvn -version` should show Maven 3.10.x and Java 25.
2. Start the local MySQL and Redis; see [docs/dev-ops/environment/README.md](docs/dev-ops/environment/README.md):

   ```shell
   cd docs/dev-ops/environment
   java InitEnv.java
   docker compose up -d --wait
   cd ../../..
   ```

   `java InitEnv.java` creates separate random passwords and preserves an existing `.env`. When upgrading, follow the [environment guide](docs/dev-ops/environment/README.md) to add the two Redis passwords and check the existing MySQL accounts. The sample defaults to project `aiox-ddd-archetype-lite`, database `aiox_ddd_archetype_lite` and user `aiox_ddd`.

3. Build and run from the repository root. The default `dev` profile connects to the environment started in the previous step:

   ```shell
   mvn clean package
   java -jar aiox-ddd-archetype-lite-app/target/aiox-ddd-archetype-lite-app.jar
   ```

   The app serves HTTP on port `8091`. You can also run `Application` directly from your IDE.

4. Run the tests. `ApiTest` reads the sample data from MySQL and `RedisCacheTest` writes to Redis, so tests are skipped by default and the build works without Docker. With the environment running:

   ```shell
   mvn verify -DskipTests=false
   ```

### Profiles

The Maven profile chosen at build time (`dev` by default, or `-P test` / `-P prod`) sets the default Spring profile; `--spring.profiles.active=...` overrides it at run time.

| Spring profile | MySQL | Redis |
|---|---|---|
| `dev`, `test` | Defaults to `127.0.0.1:13306` with the database and account in `.env` | Defaults to `127.0.0.1:6379` with Redis user `app` |
| `prod` | Set `APP_DB_HOST`, `APP_DB_NAME`, `APP_DB_USER` and `APP_DB_PASSWORD`. `APP_DB_PORT` defaults to `3306` | Set `REDIS_HOST` and `REDIS_PASSWORD`. `REDIS_PORT` defaults to `6379` and `REDIS_USERNAME` to `app` |

When launched from the project root or app module, `dev` and `test` import `docs/dev-ops/environment/.env`. Environment variables take precedence. Both `APP_DB_PASSWORD` and `REDIS_PASSWORD` are required. `prod` uses runtime configuration only.

### Caching

`RedisConfig` in the app module turns on Spring's cache abstraction, so `@Cacheable`, `@CachePut` and `@CacheEvict` store entries in Redis. Settings are under `spring.cache.redis` in `application.yml`:

- Entries expire 3 seconds after they are written (`time-to-live`); change it to suit your data.
- Keys look like `<spring.application.name>:<cache name>::<key>`, so several apps can share one Redis.
- Values are stored as JSON with their type recorded, so they read back as the original objects. Only types in the app's own package and common JDK types (`java.lang`, `java.math`, `java.time`, `java.util`) can be read back; to cache other types, add their package in `RedisConfig`.

To read and write Redis directly, inject the `StringRedisTemplate` that Spring Boot configures.

## Generating a new project with the archetype

Run this in the directory that will hold the new project. Maven resolves the archetype from [Maven Central](https://central.sonatype.com/artifact/dev.aiox/aiox-ddd-archetype-lite/1.0). The example generates `order-service`.

```shell
mvn -B org.apache.maven.plugins:maven-archetype-plugin:3.4.1:generate "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-lite" "-DarchetypeVersion=1.0" "-DgroupId=com.example" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT" "-Dpackage=com.example.orders"
cd order-service
mvn clean package
```

If you see `Archetype not found in any catalog`, Maven uses the full coordinates in the command to download the archetype from Central. A successful generation ends with `BUILD SUCCESS` and requires no local installation.

| Parameter | Meaning |
|---|---|
| `groupId` | The new project's groupId |
| `artifactId` | The new project's name, also the prefix of every module (`order-service-app`, `order-service-domain`, …) |
| `version` | The new project's version |
| `package` | Java root package; defaults to the `groupId` |

### What you get

- The same six modules as the sample project, with Java packages renamed to the `package` parameter.
- `docs/dev-ops`: the local environment and container scripts. In `.env.example`, `COMPOSE_PROJECT_NAME` is the `artifactId`, and `APP_DB_NAME` is the `artifactId` with `-` replaced by `_` (`order_service`), so several projects' environments can coexist. The app account is `app`.
- `.gitignore`, which also ignores `docs/dev-ops/environment/.env`.
- The executable JAR at `order-service-app/target/order-service-app.jar`.
- Running `sh build.sh` in `order-service-app` builds the local image `aiox/order-service-app:1.0-SNAPSHOT`. The sample project uses `aiox/aiox-ddd-archetype-lite-app:1.0-SNAPSHOT`. Both use the Compose service name `app`.

In IntelliJ IDEA, set the project SDK to JDK 25 and select the same Maven installation and local repository your terminal uses. More details are in [scaffold-lite/README.md](scaffold-lite/README.md) (in Chinese).

## Maintaining the archetype

The sample project and `archetype-resources/` are **two copies that must be kept in sync**. After changing the sample project, make the same change in the template; otherwise newly generated projects will differ from the sample.

The sample and generated projects each declare `maven-archetype-plugin` once in their root POM. Only an explicit invocation of `archetype:create-from-project` extracts a template. Regular builds leave the files in `scaffold-lite` untouched.

**Template variables**: filtered files are processed by Velocity, which replaces `${artifactId}`, `${rootArtifactId}`, `${version}`, `${package}` and so on. `archetype-metadata.xml` decides which files are filtered:

| Filtered? | Files |
|---|---|
| Yes | `*.java` in modules, every `pom.xml`, `*.xml` and `*.yml` under `src/main/resources`, the app module's `Dockerfile` and `build.sh`, the root `README.md`, `docs/dev-ops/app/*.sh`, `docs/dev-ops/app/*.yml`, `docs/dev-ops/environment/.env.example` |
| No | `__gitignore__`, `__gitattributes__` and the environment files `InitEnv.java`, `docker-compose.yml`, `README*.md`, `sql/*.sql`, `redis/*.conf`, `redis/*.acl` and `redis/*.sh` |

**Things to watch:**

- In filtered files, Velocity processes directives starting with `#` and comments starting with `##`, and replaces `${...}` references it knows. To keep a literal `#` or `$`, use `${symbol_pound}` or `${symbol_dollar}` as the existing templates do. Spring placeholders in the template's `application*.yml` are written as `${symbol_dollar}{APP_DB_HOST:127.0.0.1}`. Markdown files use `##` for headings, so keep them in an unfiltered file set.
- The generator renames `__gitignore__` and `__gitattributes__` to `.gitignore` and `.gitattributes`. These keep local secrets and logs out of Git and check out shell scripts with LF line endings.
- The two copies of `docs/dev-ops/environment` should be identical except for `.env.example`, whose `COMPOSE_PROJECT_NAME`, `APP_DB_NAME` and `APP_DB_USER` differ. Check with:

  ```shell
  diff -r -x .env -x .env.example docs/dev-ops/environment scaffold-lite/src/main/resources/archetype-resources/docs/dev-ops/environment
  ```

- Keep the image name and version in sync between the app module’s `build.sh` and `docs/dev-ops/app/docker-compose-1.0.yml`. Both `start.sh` and `stop.sh` delegate to Compose. The test project uses `aiox/aiox-ddd-app:1.0.0-SNAPSHOT`.

### Testing the archetype

Run `mvn -f scaffold-lite/pom.xml clean verify` from the repository root to generate and build the six-module test project. The MySQL and Redis tests are skipped by default, so Docker is optional. To try local changes, replace `verify` with `install` and add `"-DarchetypeCatalog=local"` to the generation command. Use a separate snapshot version for development so a local install cannot replace the downloaded release.

[`archetype.properties`](scaffold-lite/src/test/resources/projects/basic/archetype.properties) sets the Maven coordinates `dev.aiox:aiox-ddd:1.0.0-SNAPSHOT` and Java base package `dev.aiox.scaffold` for the `basic` test project only. [`goal.txt`](scaffold-lite/src/test/resources/projects/basic/goal.txt) tells Maven to run `verify` after generation. When you create a project with `archetype:generate`, the command supplies its coordinates and package.

To run the generated project's MySQL and Redis integration tests, make sure local ports `13306` and `6379` are free, then run these commands from the repository root.

```shell
mvn -f scaffold-lite/pom.xml clean verify
cd scaffold-lite/target/test-classes/projects/basic/project/aiox-ddd
cd docs/dev-ops/environment
java InitEnv.java
docker compose up -d --wait
cd ../../..
mvn verify -DskipTests=false
cd docs/dev-ops/environment
docker compose down
```

The test project takes its name from `artifactId`. The `down` command keeps its MySQL volume. `mvn clean` removes the generated project and its `.env` under `target`. Before reusing that volume, save the file securely outside `target` and restore it after regeneration.

### Publishing to Maven Central

Publish only `scaffold-lite/pom.xml`. Choose a new release version and update `archetypeVersion` in the generation examples. The sample and generated projects have independent versions. The [public signing key for 1.0](https://keyserver.ubuntu.com/pks/lookup?op=get&search=0xcdd5bedfb6f108ffc9d760732bb0c632d09c6a91) has fingerprint `CDD5BEDFB6F108FFC9D760732BB0C632D09C6A91`.

Configure [Maven GPG signing](https://maven.apache.org/plugins/maven-gpg-plugin/sign-mojo.html) and keep the private key and passphrase outside the repository. Run these commands from the repository root. The `release` profile builds a signed bundle with checksums and skips upload by default.

```shell
mvn -f scaffold-lite/pom.xml -Prelease clean deploy
jar --create --file scaffold-lite/target/central-publishing/aiox-central.zip --no-manifest -C scaffold-lite/target/central-staging dev
```

The second command ensures ZIP paths use `/` on Windows. Check that `aiox-central.zip` contains only the intended version, then upload it to the [Central Portal](https://central.sonatype.com/publishing/deployments). After validation, confirm publication manually. Published versions cannot be overwritten.

## References

- If downloads from Maven Central are slow, add a mirror such as Aliyun to your Maven `settings.xml`:

  ```xml
  <mirrors>
    <mirror>
      <id>alimaven</id>
      <mirrorOf>central</mirrorOf>
      <name>aliyun maven</name>
      <url>https://maven.aliyun.com/nexus/content/repositories/central/</url>
    </mirror>
  </mirrors>
  ```
