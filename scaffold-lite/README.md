# aiox-ddd-archetype-lite - DDD 脚手架

[Maven Central](https://central.sonatype.com/artifact/dev.aiox/aiox-ddd-archetype-lite/1.0) 坐标为 `dev.aiox:aiox-ddd-archetype-lite:1.0`。生成的工程使用 JDK 25、Spring Boot 4.2、MySQL 8.4、MyBatis，以及基于 Redis 的 Spring Cache，并带有用 Docker Compose 启动的本地 MySQL、Redis 环境。

## 生成工程

先用 `mvn -version` 确认 Maven 3.10.x 和 JDK 25。在存放新项目的目录中执行以下命令，无需克隆仓库或先安装脚手架。`archetypeVersion` 指定脚手架版本，`version` 指定新工程的版本。`package` 省略时与 `groupId` 相同。

```shell
mvn -B org.apache.maven.plugins:maven-archetype-plugin:3.4.1:generate "-DarchetypeGroupId=dev.aiox" "-DarchetypeArtifactId=aiox-ddd-archetype-lite" "-DarchetypeVersion=1.0" "-DgroupId=com.example" "-DartifactId=order-service" "-Dversion=1.0-SNAPSHOT" "-Dpackage=com.example.orders"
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
| `docs/dev-ops/app` | `start.sh` 和 `stop.sh` 调用 Compose 服务 `app`，使用应用镜像，例如 `aiox/order-service-app:1.0-SNAPSHOT`，并连接上述环境的 Docker 网络 |
