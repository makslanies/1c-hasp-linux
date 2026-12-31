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

# Копирование дистрибутивов
COPY distrib/1s_install/server64_with_all_clients_8_3_27_1989.zip /tmp/1c.zip
COPY distrib/postgres/postgresql_18.1_2_ubuntu_20.04_x86_64_install.tar.bz2 /tmp/postgres.tar.bz2

# Распаковка 1С
RUN cd /tmp && unzip -q 1c.zip && rm 1c.zip

# Скрипт установки 1С
COPY install-1c.sh /install-1c.sh
RUN chmod +x /install-1c.sh

# Настройка Apache
RUN echo "Listen 80" > /etc/apache2/ports.conf

# Создание директорий
RUN mkdir -p /var/log/1c /opt/1cv8

EXPOSE 80 443 1540-1541 1560-1591

CMD ["/bin/bash", "-c", "if [ ! -d /opt/1cv8/x86_64/8.3.27.1989 ]; then /install-1c.sh; fi && service apache2 start && if [ -f /opt/1cv8/x86_64/current/ragent ]; then /opt/1cv8/x86_64/current/ragent; fi && tail -f /dev/null"]
