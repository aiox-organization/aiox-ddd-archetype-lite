#!/bin/sh
set -eu
cd "$(dirname "$0")"

docker compose -p aiox-ddd-archetype-lite-app --env-file ../environment/.env \
    -f docker-compose-1.0.yml up -d --wait --wait-timeout 90 app
echo "应用容器已就绪。查看日志可执行 docker logs -f aiox-ddd-archetype-lite"
