# ${artifactId} - DDD 脚手架 - @cc

使用系统环境变量中的 JDK 25 和 Maven 3.10.x。在项目根目录构建并启动 Spring Boot 4.2.0 应用。

```shell
cd docs/dev-ops/environment
cp .env.example .env
docker compose up -d --wait
cd ../../..

mvn -v
mvn clean verify
java -jar ${artifactId}-app/target/${artifactId}-app.jar
```

如需以容器运行，在 `${artifactId}-app` 目录执行 `sh build.sh` 构建镜像 `aixo/${artifactId}-app:${version}`，然后按[本地环境说明](docs/dev-ops/environment/README.zh-CN.md)启动 Compose 服务 `app`。

默认端口为 8091。`docs/dev-ops/environment` 提供 MySQL 和 Redis，MySQL 首次启动时自动建表并载入示例数据（`docs/dev-ops/environment/sql/`）。`dev` 和 `test` 默认连接 `127.0.0.1:13306`，可用 `APP_DB_HOST`、`APP_DB_PORT`、`APP_DB_NAME`、`APP_DB_USER`、`APP_DB_PASSWORD` 覆盖；`prod` 必须通过这些环境变量传入连接信息。Redis 默认连接 `127.0.0.1:6379`，可用 `REDIS_HOST`、`REDIS_PORT`、`REDIS_PASSWORD` 覆盖，`prod` 必须设置 `REDIS_HOST`。Spring Cache（`@Cacheable` 等）的数据保存在 Redis 中，默认 3 秒过期，见 `application.yml` 中的 `spring.cache.redis`。测试需要 MySQL 和 Redis，默认跳过，环境启动后执行 `mvn verify -DskipTests=false` 运行。

- docker 使用文档：[https://bugstack.cn/md/road-map/docker.html](https://bugstack.cn/md/road-map/docker.html)
- DDD 教程；
  - [DDD 概念理论](https://bugstack.cn/md/road-map/ddd-guide-01.html)
  - [DDD 建模方法](https://bugstack.cn/md/road-map/ddd-guide-02.html)
  - [DDD 工程模型](https://bugstack.cn/md/road-map/ddd-guide-03.html)
  - [DDD 架构设计](https://bugstack.cn/md/road-map/ddd.html)
  - [DDD 建模案例](https://bugstack.cn/md/road-map/ddd-model.html)

