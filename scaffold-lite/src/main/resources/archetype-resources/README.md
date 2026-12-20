# ${artifactId} - DDD 脚手架 - @cc

使用系统环境变量中的 JDK 25 和 Maven 3.10.x。在项目根目录构建并启动 Spring Boot 4.2.0 应用。

```shell
cd docs/dev-ops/environment
java InitEnv.java
docker compose up -d --wait
cd ../../..

mvn -v
mvn clean verify
java -jar ${artifactId}-app/target/${artifactId}-app.jar
```

如需以容器运行，在 `${artifactId}-app` 目录执行 `sh build.sh` 构建镜像 `aixo/${artifactId}-app:${version}`，然后按[本地环境说明](docs/dev-ops/environment/README.zh-CN.md)启动 Compose 服务 `app`。

应用监听 8091。首次运行 `java InitEnv.java` 会创建包含独立随机密码的 `docs/dev-ops/environment/.env`，已有文件不会被覆盖。MySQL 首次启动时按顺序执行 `sql/` 下的脚本。Redis 使用 ACL，Spring Cache 默认 3 秒过期。

从工程根目录或 app 模块运行时，`dev`、`test` 自动读取本地 `.env`，默认连接 `127.0.0.1:13306` 和 `127.0.0.1:6379`。环境变量可以覆盖本地配置。`prod` 需要传入 `APP_DB_HOST`、`APP_DB_NAME`、`APP_DB_USER`、`APP_DB_PASSWORD`、`REDIS_HOST` 和 `REDIS_PASSWORD`，`APP_DB_PORT` 默认 3306，`REDIS_PORT` 默认 6379，`REDIS_USERNAME` 默认 `app`。

集成测试默认跳过。启动中间件后可以在根目录执行 `mvn verify -DskipTests=false`。
