#!/bin/bash
set -e

if [ ! -d /opt/1cv8/x86_64/8.3.27.1989 ]; then
    /install-1c.sh
fi

# Ожидание готовности PostgreSQL перед стартом кластера 1С
if [ -n "${POSTGRES_HOST:-}" ]; then
    echo "Ожидание PostgreSQL (${POSTGRES_HOST}:5432)..."
    for _ in $(seq 1 30); do
        if timeout 1 bash -c "cat < /dev/null > /dev/tcp/${POSTGRES_HOST}/5432" 2>/dev/null; then
            break
        fi
        sleep 1
    done
fi

service apache2 start

if [ -f /opt/1cv8/x86_64/current/ragent ]; then
    exec /opt/1cv8/x86_64/current/ragent
fi

echo "Ошибка: /opt/1cv8/x86_64/current/ragent не найден" >&2
exit 1
