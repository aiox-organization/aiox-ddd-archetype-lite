# aixo-ddd-archetype-lite - DDD 脚手架

此目录构建本地 Maven Archetype `dev.aixo:aixo-ddd-archetype-lite:2.5-SNAPSHOT`。生成的工程使用 JDK 25、Spring Boot 4.2、MySQL 8.4、MyBatis，以及基于 Redis 的 Spring Cache，并带有用 Docker Compose 启动的本地 MySQL、Redis 环境。

源码见 [GitHub 仓库](https://github.com/aiox-organization/aixo-ddd-archetype-lite)，模板维护方法见[根目录 README](../README.zh-CN.md)。

## 安装脚手架

在仓库根目录运行以下命令。确认 `mvn -version` 的输出显示环境中的 Maven 3.10.x 和 JDK 25。

```shell
mvn -version
mvn -f scaffold-lite/pom.xml clean install
```

如果本地安装过旧版，重新安装后请在 IDE 或生成脚本中选择 `dev.aixo:aixo-ddd-archetype-lite:2.5-SNAPSHOT`。已有业务工程可以继续使用原来的坐标。

安装时，Maven 会根据 [`archetype.properties`](src/test/resources/projects/basic/archetype.properties) 生成测试工程 `dev.aixo:aixo-ddd:1.0.0-SNAPSHOT`，Java 根包为 `dev.aixo.scaffold`。这些参数只用于 `basic` 测试，不影响下方创建的 `order-service`。

测试工程位于仓库根目录下的 `scaffold-lite/target/test-classes/projects/basic/project/aixo-ddd/`。Maven 按 [`goal.txt`](src/test/resources/projects/basic/goal.txt) 执行 `verify`，默认跳过需要 MySQL 和 Redis 的测试。完整测试步骤见[验证脚手架](../README.zh-CN.md#验证脚手架)。

## 生成工程

在存放新项目的目录中生成 `order-service`，可在 PowerShell 或其他终端执行。按需修改工程坐标和 Java 包名，`package` 省略时与 `groupId` 相同。

```shell
mvn -B org.apache.maven.plugins:maven-archetype-plugin:3.4.1:generate "-DarchetypeCatalog=local" "-DarchetypeGroupId=dev.aixo" "-DarchetypeArtifactId=aixo-ddd-archetype-lite" "-DarchetypeVersion=2.5-SNAPSHOT" "-DgroupId=com.example" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT" "-Dpackage=com.example.orders"
```

## 运行生成的工程

先启动本地 MySQL 和 Redis，MySQL 首次启动时自动建表并导入示例数据；然后构建并运行应用：

```shell
cd order-service/docs/dev-ops/environment
java InitEnv.java
docker compose up -d --wait
cd ../../..
mvn clean package
java -jar order-service-app/target/order-service-app.jar
```

`java InitEnv.java` 创建独立的随机密码，已有 `.env` 会保留。`dev` 和 `test` 从工程根目录或 app 模块启动时会自动加载这个文件。应用 HTTP 端口为 8091。测试需要 MySQL 和 Redis，默认跳过，环境启动后执行 `mvn verify -DskipTests=false` 运行。环境的端口、账号、常用命令以及以容器运行应用的方法，见生成工程中的 `docs/dev-ops/environment/README.zh-CN.md`。

使用 IntelliJ IDEA 时，将项目 SDK 设为 JDK 25，并选择终端正在使用的 Maven 安装及本地仓库。

## 生成的工程

| 模块 / 目录 | 内容 |
| --- | --- |
| `*-api` | 对外接口定义和统一响应 |
| `*-app` | Spring Boot 入口、各环境配置、Redis 缓存配置、MyBatis Mapper 和集成测试 |
| `*-domain` | 领域模型、领域服务，以及 `xxx/adapter/port`、`xxx/adapter/repository` 和 `yyy/repository` 中的接口 |
| `*-infrastructure` | MyBatis Mapper 接口和外部服务适配 |
| `*-trigger` | HTTP、任务与消息入口，依赖 `api`、`domain` 和 `types` |
| `*-types` | 公用常量、响应码和异常 |
| `docs/dev-ops/environment` | 本地 MySQL、Redis 和管理界面。`.env.example` 中的项目名取 `artifactId`，库名取把 `-` 换成 `_` 的 `artifactId`，应用账号为 `app` |
| `docs/dev-ops/app` | `start.sh` 和 `stop.sh` 调用 Compose 服务 `app`，使用应用镜像，例如 `aixo/order-service-app:1.0-SNAPSHOT`，并连接上述环境的 Docker 网络 |
