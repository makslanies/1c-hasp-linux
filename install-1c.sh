#!/bin/bash
set -e

echo "=== Установка 1С:Предприятие 8.3.27.1989 ==="

# Поиск установщика
INSTALLER=$(find /tmp -name "setup-full-*.run" -type f)

if [ -z "$INSTALLER" ]; then
    echo "Ошибка: установщик не найден"
    exit 1
fi

echo "Найден установщик: $INSTALLER"
chmod +x "$INSTALLER"

# Установка 1С (только сервер, без GUI)
"$INSTALLER" --mode unattended \
    --enable-components server,server_admin,ws,ru,additional_admin_functions,liberica_jre \
    --disable-components client_full,client_thin_fib

# Создание симлинка на текущую версию
ln -sf /opt/1cv8/x86_64/8.3.27.1989 /opt/1cv8/x86_64/current

# Настройка конфигурации
cat >> /opt/1cv8/conf/conf.cfg <<EOF

JavaHome=/opt/1cv8/x86_64/current/jre
JAVA_HOME=/opt/1cv8/x86_64/current/jre
UpdateDBCfg=v2
EOF

# Настройка Apache для 1С
cat > /etc/apache2/conf-available/1c.conf <<EOF
LoadModule _1cws_module "/opt/1cv8/x86_64/current/wsap24.so"

<Directory "/var/www/html">
    Options Indexes Includes
    AllowOverride All
    Require all granted
</Directory>
EOF

a2enconf 1c

# Очистка
rm -rf /tmp/setup-full-*.run /tmp/docs /tmp/licenses /tmp/readme

echo "=== Установка завершена ==="
