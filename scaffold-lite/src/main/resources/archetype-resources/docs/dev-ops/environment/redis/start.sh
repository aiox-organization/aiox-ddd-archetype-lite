#!/bin/sh
set -eu
umask 077

# 只将 Redis ACL 使用的密码摘要写入容器临时目录。
app_hash=$(printf '%s' "$REDIS_PASSWORD" | sha256sum)
admin_hash=$(printf '%s' "$REDIS_ADMIN_PASSWORD" | sha256sum)
sed -e "s/APP_HASH/${app_hash%% *}/" -e "s/ADMIN_HASH/${admin_hash%% *}/" \
    /usr/local/etc/redis/users.acl > /tmp/users.acl
unset REDIS_PASSWORD REDIS_ADMIN_PASSWORD
exec redis-server /usr/local/etc/redis/redis.conf
