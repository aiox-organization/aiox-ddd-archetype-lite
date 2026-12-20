#!/bin/sh
set -eu
cd "$(dirname "$0")"

exec docker compose -p ${artifactId}-app --env-file ../environment/.env \
    -f docker-compose-1.0.yml stop app
