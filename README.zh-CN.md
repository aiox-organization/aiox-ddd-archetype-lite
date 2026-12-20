# aiox-ddd-archetype-lite：轻量 DDD 工程脚手架

[English](README.md) | 简体中文

本仓库提供一套基于 DDD（领域驱动设计）分层的轻量 Spring Boot 工程模板，包含两部分：

- **示例工程**包含仓库根目录的 6 个模块，父工程坐标为 `dev.aiox:aiox-ddd-archetype-lite:1.0-SNAPSHOT`，Java 根包为 `dev.aiox`。可直接构建和运行，用来开发和验证模板。
- **[Maven 脚手架](scaffold-lite/README.md)** 的坐标为 `dev.aiox:aiox-ddd-archetype-lite:1.0`，可用一条命令生成结构相同的新工程。

本地 MySQL、Redis 环境以及以容器运行应用的说明见 **[docs/dev-ops/environment/README.zh-CN.md](docs/dev-ops/environment/README.zh-CN.md)**。

## 技术栈

| 类别 | 选型 |
|---|---|
| 基础 | JDK 25、Maven 3.10.x、Spring Boot 4.2 |
| 持久化 | MySQL 8.4、MyBatis |
| 缓存 | Redis 7.4、Spring Data Redis、Spring Cache（`@Cacheable` 等注解） |
| 工具 | Guava、Fastjson、Commons Lang 3、JWT（jjwt、java-jwt） |
| 本地环境 | Docker Compose：MySQL、Redis、phpMyAdmin、Redis Commander |

## 仓库结构

```text
aiox-ddd-archetype-lite
├── aiox-ddd-archetype-lite-app               # 启动、配置、集成测试
├── aiox-ddd-archetype-lite-trigger           # 触发层：HTTP、MQ 监听、定时任务
├── aiox-ddd-archetype-lite-api               # 对外接口定义（DTO、统一响应）
├── aiox-ddd-archetype-lite-domain            # 领域层：业务逻辑
├── aiox-ddd-archetype-lite-infrastructure    # 基础设施层：数据库、缓存、外部调用
├── aiox-ddd-archetype-lite-types             # 通用类型：常量、响应码、异常
├── docs/dev-ops
│   ├── environment/                          # 本地 MySQL 与 Redis，见其中的 README.zh-CN.md
│   └── app/                                  # 以容器运行应用
└── scaffold-lite                             # Maven 脚手架 aiox-ddd-archetype-lite
    └── src/main/resources
        ├── META-INF/maven/archetype-metadata.xml   # 脚手架描述：哪些文件、是否替换变量
        └── archetype-resources/                    # 生成新工程时使用的模板文件
```

## 分层架构

### 模块职责

| 模块 | 职责 | 内容 | 依赖 |
|---|---|---|---|
| `app` | 应用入口、全局配置、各环境的配置文件 | `Application`、线程池与 Redis 缓存配置、`application-{dev,test,prod}.yml`、MyBatis Mapper、`ApiTest`、`RedisCacheTest` | trigger、infrastructure |
| `trigger` | 使用 API 契约接收外部请求，调用领域服务 | `http/`、`listener/`、`job/` | api、domain、types |
| `api` | 对外暴露的接口和数据对象，可单独打包给调用方 | `dto/`、`response/Response` | — |
| `domain` | 核心业务：聚合、实体、值对象、领域服务，以及仓储和外部适配的**接口** | `domain/xxx/{model,service,adapter}` | types |
| `infrastructure` | 实现领域层定义的接口：数据库、缓存、外部网关 | `dao/EmployeeMapper`、`dao/po`、`adapter/`、`gateway/`、`redis/` | domain |
| `types` | 各层共用的基础类型 | `Constants`、`ResponseCode`、`AppException` | — |

### 依赖关系

```text
app
├── trigger
│   ├── api
│   ├── domain ──→ types
│   └── types
└── infrastructure ──→ domain
```

- **依赖倒置**：`domain` 只定义仓储和外部适配接口，由 `infrastructure` 实现。领域层因此不依赖 MyBatis 等具体技术，替换实现时不影响业务代码。
- **调用方向**：`trigger` → `domain` 领域服务 → 仓储或适配接口 → `infrastructure` 实现。
- **新增业务领域**时，可参照 `domain/xxx` 组织 `model/aggregate`、`model/entity`、`model/valobj` 和 `service`。外部接口放入 `adapter/port`，仓储接口放入 `adapter/repository`。只需要仓储接口时，也可参照 `domain/yyy/repository`。
- **应用服务层**：模板没有提供 application/case 层。工程较大、需要编排多个领域时，可在生成工程后自行新增该模块。

## 快速开始（示例工程）

1. 确认工具链：`mvn -version` 应显示 Maven 3.10.x，Java 版本为 25。
2. 启动本地 MySQL 和 Redis，参见 [docs/dev-ops/environment/README.zh-CN.md](docs/dev-ops/environment/README.zh-CN.md)：

   ```shell
   cd docs/dev-ops/environment
   java InitEnv.java
   docker compose up -d --wait
   cd ../../..
   ```

   `java InitEnv.java` 为新环境生成独立随机密码，保留已有 `.env`。从旧版升级时先按[本地环境说明](docs/dev-ops/environment/README.zh-CN.md)补充两个 Redis 密码，并核对已有 MySQL 账号。默认项目名为 `aiox-ddd-archetype-lite`，库名为 `aiox_ddd_archetype_lite`，应用账号为 `aiox_ddd`。

3. 在仓库根目录构建并运行（默认使用 `dev` 配置，连接上一步启动的环境）：

   ```shell
   mvn clean package
   java -jar aiox-ddd-archetype-lite-app/target/aiox-ddd-archetype-lite-app.jar
   ```

   应用 HTTP 端口为 `8091`。也可以在 IDE 中直接运行 `Application`。

4. 运行测试。`ApiTest` 从 MySQL 读取示例数据，`RedisCacheTest` 读写 Redis，因此测试默认跳过，构建不依赖 Docker。环境启动后执行：

   ```shell
   mvn verify -DskipTests=false
   ```

### 配置环境

构建时选择的 Maven profile（默认 `dev`，或 `-P test`、`-P prod`）决定默认的 Spring profile，运行时可用 `--spring.profiles.active=...` 覆盖。

| Spring profile | MySQL | Redis |
|---|---|---|
| `dev`、`test` | 默认 `127.0.0.1:13306`，本地库名和账号见 `.env` | 默认 `127.0.0.1:6379`，使用 Redis 的 `app` 账号 |
| `prod` | 需提供 `APP_DB_HOST`、`APP_DB_NAME`、`APP_DB_USER` 和 `APP_DB_PASSWORD`，`APP_DB_PORT` 默认 `3306` | 需提供 `REDIS_HOST` 和 `REDIS_PASSWORD`，`REDIS_PORT` 默认 `6379`，`REDIS_USERNAME` 默认 `app` |

`dev` 和 `test` 从项目根目录或 app 模块目录启动时会加载 `docs/dev-ops/environment/.env`。环境变量优先。`APP_DB_PASSWORD` 和 `REDIS_PASSWORD` 均无内置默认值。`prod` 只读取运行时配置。

### 缓存

app 模块中的 `RedisConfig` 开启了 Spring 缓存抽象，`@Cacheable`、`@CachePut`、`@CacheEvict` 的数据保存在 Redis 中。相关配置位于 `application.yml` 的 `spring.cache.redis`：

- 缓存写入 3 秒后过期（`time-to-live`），请按数据特点调整。
- key 的格式为 `<spring.application.name>:<缓存名>::<key>`，多个应用可以共用一个 Redis。
- 缓存值以 JSON 保存并记录类型，读取时还原为原对象。只允许读回本工程包下的类型和常用 JDK 类型（`java.lang`、`java.math`、`java.time`、`java.util`）；缓存其他类型时，在 `RedisConfig` 中加入其包名。

需要直接读写 Redis 时，注入 Spring Boot 自动配置的 `StringRedisTemplate`。

## 使用脚手架生成新工程

在存放新项目的目录中执行以下命令。Maven 会从 [Maven Central](https://central.sonatype.com/artifact/dev.aiox/aiox-ddd-archetype-lite/1.0) 获取脚手架，生成 `order-service`。

```shell
mvn -B org.apache.maven.plugins:maven-archetype-plugin:3.4.1:generate "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-lite" "-DarchetypeVersion=1.0" "-DgroupId=com.example" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT" "-Dpackage=com.example.orders"
cd order-service
mvn clean package
```

若看到 `Archetype not found in any catalog`，Maven 会按命令中的完整坐标继续从 Central 下载。生成命令显示 `BUILD SUCCESS` 即可，无需手动安装脚手架。

| 参数 | 说明 |
|---|---|
| `groupId` | 新工程的 groupId |
| `artifactId` | 新工程名，也是各模块名前缀（`order-service-app`、`order-service-domain`……） |
| `version` | 新工程版本 |
| `package` | Java 根包，默认与 `groupId` 相同 |

### 生成结果

- 与示例工程相同的 6 个模块，Java 包名替换为 `package` 参数。
- `docs/dev-ops`：本地环境和容器脚本。`.env.example` 中的 `COMPOSE_PROJECT_NAME` 取 `artifactId`，`APP_DB_NAME` 取把 `-` 换成 `_` 的 `artifactId`（`order_service`），所以多个工程的环境可以共存。应用账号为 `app`。
- `.gitignore`，其中也忽略了 `docs/dev-ops/environment/.env`。
- 可执行 JAR 位于 `order-service-app/target/order-service-app.jar`。
- 在 `order-service-app` 下运行 `sh build.sh` 会构建本地镜像 `aiox/order-service-app:1.0-SNAPSHOT`。示例工程对应的镜像为 `aiox/aiox-ddd-archetype-lite-app:1.0-SNAPSHOT`。两者的 Compose 服务名均为 `app`。

使用 IntelliJ IDEA 时，将项目 SDK 设为 JDK 25，并选择终端正在使用的 Maven 安装及本地仓库。更多说明见 [scaffold-lite/README.md](scaffold-lite/README.md)。

## 维护脚手架

示例工程和 `archetype-resources/` 是**两份需要同步维护**的文件。修改示例工程后，要把相同的改动同步到模板中，否则生成的新工程会与示例工程不一致。

示例工程和生成工程各自在根 POM 中声明 `maven-archetype-plugin`，子模块无需重复配置。只有显式调用 `archetype:create-from-project` 才会从工程提取模板。常规构建不会改写 `scaffold-lite` 中的文件。

**模板变量**：被过滤（filtered）的文件会经过 Velocity 处理，`${artifactId}`、`${rootArtifactId}`、`${version}`、`${package}` 等会被替换。是否过滤由 `archetype-metadata.xml` 决定：

| 是否过滤 | 文件 |
|---|---|
| 过滤 | 模块内的 `*.java`、所有 `pom.xml`、`src/main/resources` 下的 `*.xml` 和 `*.yml`、app 模块的 `Dockerfile` 和 `build.sh`、根目录 `README.md`、`docs/dev-ops/app/*.sh`、`docs/dev-ops/app/*.yml`、`docs/dev-ops/environment/.env.example` |
| 不过滤 | `__gitignore__`、`__gitattributes__`，以及 `docs/dev-ops/environment` 下的 `InitEnv.java`、`docker-compose.yml`、`README*.md`、`sql/*.sql`、`redis/*.conf`、`redis/*.acl` 和 `redis/*.sh` |

**注意事项：**

- 被过滤的文件中，`#` 开头的 Velocity 指令和 `##` 注释会被处理，已知的 `${...}` 引用会被替换。需要保留字面 `#`、`$` 时，参照现有模板使用 `${symbol_pound}`、`${symbol_dollar}`。模板 `application*.yml` 中的 Spring 占位符写作 `${symbol_dollar}{APP_DB_HOST:127.0.0.1}`。Markdown 文件因为标题使用 `##`，应放在不过滤的文件集中。
- 模板中的 `__gitignore__` 和 `__gitattributes__` 在生成时重命名为 `.gitignore` 和 `.gitattributes`，分别用于忽略本地凭据和日志、让 Git 以 LF 检出 Shell 脚本。
- `docs/dev-ops/environment` 两份应保持一致，只有 `.env.example` 中的 `COMPOSE_PROJECT_NAME`、`APP_DB_NAME`、`APP_DB_USER` 不同。可以用下面的命令检查：

  ```shell
  diff -r -x .env -x .env.example docs/dev-ops/environment scaffold-lite/src/main/resources/archetype-resources/docs/dev-ops/environment
  ```

- 修改镜像名或版本时，同步更新 app 模块的 `build.sh` 与 `docs/dev-ops/app/docker-compose-1.0.yml`。`start.sh` 和 `stop.sh` 直接调用 Compose。测试工程的镜像为 `aiox/aiox-ddd-app:1.0.0-SNAPSHOT`。

### 验证脚手架

在仓库根目录执行 `mvn -f scaffold-lite/pom.xml clean verify`，即可生成并构建六模块测试工程。默认跳过 MySQL 和 Redis 集成测试，无需启动 Docker。要试用本地修改，可将 `verify` 改为 `install`，再给生成命令加上 `"-DarchetypeCatalog=local"`。开发期间请使用单独的快照版本，避免本地安装覆盖从 Central 下载的正式版。

[`archetype.properties`](scaffold-lite/src/test/resources/projects/basic/archetype.properties) 只配置 `basic` 测试工程的 Maven 坐标 `dev.aiox:aiox-ddd:1.0.0-SNAPSHOT` 和 Java 根包 `dev.aiox.scaffold`。[`goal.txt`](scaffold-lite/src/test/resources/projects/basic/goal.txt) 指定生成后执行 `verify`。使用 `archetype:generate` 创建新项目时，坐标和包名由生成命令指定。

要运行测试工程的 MySQL 和 Redis 集成测试，请先确认本机端口 `13306` 和 `6379` 空闲，再从仓库根目录执行以下命令。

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

测试工程目录名取自 `artifactId`。`down` 保留 MySQL 数据卷。`mvn clean` 会清理 `target` 下的测试工程及其 `.env`，复用测试卷时需提前在 `target` 外安全保存该文件并在重新生成后恢复。

### 发布到 Maven Central

只发布 `scaffold-lite/pom.xml`。每次发布选用未使用过的正式版本，并同步更新生成命令中的 `archetypeVersion`。示例工程和生成项目的版本独立管理。版本 `1.0` 的[签名公钥](https://keyserver.ubuntu.com/pks/lookup?op=get&search=0xcdd5bedfb6f108ffc9d760732bb0c632d09c6a91)指纹为 `CDD5BEDFB6F108FFC9D760732BB0C632D09C6A91`。

配置好 [Maven GPG 签名](https://maven.apache.org/plugins/maven-gpg-plugin/sign-mojo.html) 后，在仓库根目录打包。私钥和口令应保存在仓库外。`release` 默认只生成带签名和校验值的发布包，跳过上传。

```shell
mvn -f scaffold-lite/pom.xml -Prelease clean deploy
jar --create --file scaffold-lite/target/central-publishing/aiox-central.zip --no-manifest -C scaffold-lite/target/central-staging dev
```

第二条命令保证 ZIP 内的路径使用 `/`，适用于 Windows。检查 `aiox-central.zip` 只包含目标版本后，上传到 [Central Portal](https://central.sonatype.com/publishing/deployments)。校验通过后手动确认发布，已发布版本无法覆盖。

## 参考

- 从 Maven 中央仓库下载较慢时，可在 Maven 的 `settings.xml` 中配置阿里云等镜像：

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
