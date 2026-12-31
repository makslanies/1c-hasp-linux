FROM ubuntu:20.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LC_ALL=ru_RU.UTF-8
ENV LANG=ru_RU.UTF-8

# Установка базовых пакетов
RUN apt-get update && apt-get install -y \
    locales \
    unzip \
    wget \
    curl \
    apache2 \
    unixodbc \
    libfreetype6 \
    fontconfig \
    libxt6 \
    libtcmalloc-minimal4 \
    && locale-gen ru_RU.UTF-8 en_US.UTF-8 \
    && update-locale LANG=ru_RU.UTF-8 \
    && apt-get clean

# Копирование дистрибутива 1С
COPY distrib/1s_install/server64_with_all_clients_8_3_27_1989.zip /tmp/1c.zip

# Распаковка 1С
RUN cd /tmp && unzip -q 1c.zip && rm 1c.zip

# Скрипты установки и запуска 1С
COPY install-1c.sh /install-1c.sh
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /install-1c.sh /entrypoint.sh

# Настройка Apache
RUN echo "Listen 80" > /etc/apache2/ports.conf

# Создание директорий
RUN mkdir -p /var/log/1c /opt/1cv8

EXPOSE 80 443 1540-1541 1560-1591

CMD ["/entrypoint.sh"]
