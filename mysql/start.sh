#!/bin/sh
set -eu

# Reuse the initialized database and its existing MySQL accounts.
name=mysql
volume=mysql-cdc_mysql_data
image=mysql:8.0

if ! docker volume inspect "$volume" >/dev/null; then
    printf 'Required MySQL data volume is unavailable: %s\n' "$volume" >&2
    exit 1
fi

active=$(docker ps --filter "volume=$volume" --format '{{.Names}}')
if [ -n "$active" ] && [ "$active" != "$name" ]; then
    printf 'MySQL volume is already in use: %s\n' "$active" >&2
    exit 1
fi

if mounted_volume=$(docker container inspect --format '{{range .Mounts}}{{if and (eq .Type "volume") (eq .Destination "/var/lib/mysql")}}{{.Name}}{{end}}{{end}}' "$name" 2>/dev/null); then
    if [ "$mounted_volume" != "$volume" ]; then
        printf 'Container %s does not use %s at /var/lib/mysql.\n' "$name" "$volume" >&2
        exit 1
    fi
    exec docker start "$name"
fi

exec docker run --detach --pull=never \
    --name "$name" \
    --restart unless-stopped \
    --publish 127.0.0.1:3306:3306 \
    --mount "type=volume,source=$volume,target=/var/lib/mysql" \
    "$image" \
    --server-id=1 \
    --log-bin=mysql-bin \
    --binlog-format=ROW \
    --binlog-row-image=FULL \
    --gtid-mode=ON \
    --enforce-gtid-consistency=ON
