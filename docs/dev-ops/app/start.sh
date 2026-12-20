# 先启动 docs/dev-ops/environment 中的环境；数据库账号从 environment/.env 读取，应用通过同一 Docker 网络访问 mysql、redis 服务。
cd "$(dirname "$0")" || exit 1
ENV_FILE=../environment/.env
[ -f "${ENV_FILE}" ] || { echo "缺少 ${ENV_FILE}，请先复制 .env.example 为 .env"; exit 1; }
set -a; . "${ENV_FILE}"; set +a

CONTAINER_NAME=aixo-ddd-archetype-lite
IMAGE_NAME=aixo/aixo-ddd-archetype-lite-app:1.0-SNAPSHOT
PORT=8091
NETWORK=${COMPOSE_PROJECT_NAME}_my-network

echo "容器部署开始 ${CONTAINER_NAME}"

# 停止容器
docker stop ${CONTAINER_NAME}

# 删除容器
docker rm ${CONTAINER_NAME}

# 启动容器
docker run --name ${CONTAINER_NAME} \
-p ${PORT}:${PORT} \
--network "${NETWORK}" \
-e SPRING_PROFILES_ACTIVE=prod \
-e APP_DB_HOST=mysql \
-e APP_DB_PORT=3306 \
-e APP_DB_NAME \
-e APP_DB_USER \
-e APP_DB_PASSWORD \
-e REDIS_HOST=redis \
-e REDIS_PORT=6379 \
-d ${IMAGE_NAME}

echo "容器部署成功 ${CONTAINER_NAME}"

docker logs -f ${CONTAINER_NAME}
