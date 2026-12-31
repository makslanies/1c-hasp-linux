# Развертывание 1С сервера на Ubuntu 22.04

> **Отказ от ответственности (Disclaimer):**
> Данный репозиторий, все его материалы и описанные подходы предназначены **исключительно для исследовательских, образовательных и тестовых целей** в изолированных средах.
> Автор **снимает с себя всякую ответственность** за любой прямой или косвенный ущерб, потерю данных, сбои в работе систем, нарушение лицензионных соглашений и любые правовые или иные последствия, возникшие в результате использования или невозможности использования информации и кода из этого репозитория. Вся ответственность за соблюдение законодательства и условий лицензий правообладателей полностью лежит на пользователе.

Полный комплект для развертывания 1С:Предприятие 8.3 с PostgreSQL и USB HASP эмулятором.

## Компоненты

- **1С:Предприятие 8.3.27.1989** (сервер + веб-клиент)
- **PostgreSQL 18.1 (1C)** (база данных)
- **Apache 2.4** (веб-сервер)
- **USB HASP Эмулятор** (защита лицензий)

## Быстрый старт

### 0. Подготовка дистрибутивов

Перед сборкой Docker-образов необходимо загрузить дистрибутивы из официальных ресурсов или репозиториев:

- `distrib/1s_install/server64_with_all_clients_8_3_27_1989.zip`
- `distrib/postgres/postgresql_18.1_2_ubuntu_20.04_x86_64_install.tar.bz2`

### 1. Запуск 1С сервера

```bash
# Подготовить файл окружения (задайте свой пароль POSTGRES_PASSWORD)
cp .env.example .env

# Запустить контейнеры
docker-compose up -d

# Проверить статус
docker exec -it onec-server /opt/1cv8/x86_64/8.3.27.1989/rac cluster list onec-server:1541

# Веб-интерфейс
# http://localhost/ws
```

### 2. Установка HASP эмулятора

```bash
cd hasp-emulator
sudo bash docs/install.sh
```

Подробная документация: [hasp-emulator/README.md](hasp-emulator/README.md)

## Структура проекта

```
1cserver/
├── docker-compose.yml              # Конфигурация Docker
├── Dockerfile                      # Образ 1С сервера
├── Dockerfile.postgres             # Образ PostgreSQL
├── install-1c.sh                   # Скрипт установки 1С
├── distrib/                        # Дистрибутивы 1С
├── logs/                           # Логи Apache
└── hasp-emulator/                  # USB HASP эмулятор
    ├── modules/                    # Модули ядра
    ├── keys/                       # Ключи лицензий
    ├── scripts/                    # Исполняемые файлы
    ├── systemd/                    # Systemd службы
    ├── docs/                       # Документация
    └── README.md                   # Инструкция по установке
```

## Порты

| Порт | Сервис | Описание |
|------|--------|----------|
| 80 | Apache | HTTP веб-сервер |
| 443 | Apache | HTTPS (требует настройки SSL) |
| 1540-1541 | 1С | Центральный сервер кластера |
| 1560-1591 | 1С | Рабочие процессы |
| 5432 | PostgreSQL | База данных |

## Управление 1С

### Вход в контейнер

```bash
docker exec -it onec-server bash
```

### Проверка служб

```bash
# Apache
service apache2 status

# 1С сервер
ps aux | grep ragent

# Логи Apache и 1С
tail -f /var/log/apache2/access.log
tail -f /var/log/1c/rphost.log
```

### Создание информационной базы

```bash
docker exec -it onec-server bash

# Получить ID кластера
CLUSTER_ID=$(/opt/1cv8/x86_64/8.3.27.1989/rac cluster list onec-server:1541 | grep "cluster" | awk '{print $3}')

# Создать базу
/opt/1cv8/x86_64/8.3.27.1989/rac infobase \
  --cluster=$CLUSTER_ID \
  create \
  --name=test_base \
  --dbms=PostgreSQL \
  --db-server=postgres \
  --db-name=test_db \
  --db-user=postgres \
  --db-pwd=postgres \
  --locale=ru
```

## Управление HASP эмулятором

```bash
# Статус
sudo systemctl status usbhaspemul

# Перезапуск
sudo systemctl restart usbhaspemul

# Проверка USB устройства
lsusb | grep HASP

# Логи
sudo journalctl -u usbhaspemul -f
```

## Интеграция HASP с 1С контейнером

### Сетевой доступ (локально или на удалённом компьютере)

HASP-эмулятор и Sentinel LDK можно развернуть как на том же хосте с 1С-контейнерами, так и **на отдельном удалённом компьютере** в сети, связав его с сервером 1С по TCP/IP (порт `1947`).

1. На хосте с HASP (локальном или удалённом) установите эмулятор (`sudo bash hasp-emulator/docs/install.sh`) и убедитесь, что Sentinel LDK (`hasplmd`, `aksusbd`) слушает порт `1947` и порт открыт в фаерволе (`1947/tcp`, `1947/udp`).
2. В `docker-compose.yml` укажите IP-адрес хоста с HASP (для локального хоста — IP шлюза Docker-сети, например `172.18.0.1`; для удалённого компьютера — его IP-адрес в сети):

```yaml
# docker-compose.yml
environment:
  HASP_REALTIME_SERVER: 172.18.0.1  # или IP удалённого компьютера с HASP
```

**Проверка доступности:**

```bash
# Проверить Sentinel LDK на хосте с HASP
sudo systemctl status hasplmd aksusbd
sudo ss -tulpn | grep 1947

# Проверить доступность из контейнера 1С (укажите IP хоста с HASP)
docker exec onec-server bash -c "timeout 2 bash -c 'cat < /dev/null > /dev/tcp/172.18.0.1/1947' && echo 'OK'"
```

**Конфигурация nethasp.ini:**

Файл `/opt/1cv8/conf/nethasp.ini` в контейнере (укажите тот же IP):

```ini
[NH_COMMON]
NH_TCPIP = Enabled
NH_IPX = Disabled
NH_NETBIOS = Disabled
NH_SERVER_ADDR = 172.18.0.1
```

### Проверка лицензий в 1С

1. Открыть веб-интерфейс: http://localhost/ws
2. Создать информационную базу
3. Проверить лицензии: **Справка** → **О программе** → **Лицензии**

Должно отображаться: **1C:Enterprise 8.x, 20 licenses**

## Первая установка

### 1. Установка 1С в контейнер

Если 1С еще не установлена:

```bash
docker exec -it onec-server bash /install-1c.sh
docker-compose restart onec-server
```

### 2. Установка HASP эмулятора

```bash
cd hasp-emulator
sudo bash docs/install.sh
```

### 3. Настройка интеграции HASP с 1С

После установки HASP эмулятора:

```bash
# Проверить, что Sentinel LDK работает
sudo systemctl status hasplmd aksusbd

# Проверить порт 1947
sudo ss -tulpn | grep 1947

# Перезапустить 1С контейнер
cd ~/1cserver
docker-compose restart onec-server

# Проверить доступность HASP из контейнера
docker exec onec-server bash -c "timeout 2 bash -c 'cat < /dev/null > /dev/tcp/172.18.0.1/1947' && echo '✅ HASP доступен' || echo '❌ HASP недоступен'"
```

## Добавление лицензий

1. Создать JSON файл с ключом (формат в `hasp-emulator/docs/JSON_FORMAT.md`)
2. Скопировать в `/etc/usbhaspkey/`
3. Перезапустить службу: `sudo systemctl restart usbhaspemul`

## Резервное копирование

### Создание бэкапа

```bash
# База данных
docker exec postgres pg_dump -U postgres test_db > backup_$(date +%Y%m%d).sql

# Конфигурация 1С
docker cp onec-server:/opt/1cv8/conf ./1c-conf-backup

# HASP ключи
sudo cp -r /etc/usbhaspkey ./hasp-keys-backup
```

### Восстановление

```bash
# База данных
cat backup.sql | docker exec -i postgres psql -U postgres test_db

# HASP ключи
sudo cp hasp-keys-backup/*.json /etc/usbhaspkey/
sudo systemctl restart usbhaspemul
```

## Troubleshooting

### 1С не запускается

```bash
# Проверить логи
docker logs onec-server
docker exec -it onec-server tail -f /var/log/1c/rphost.log
```

### HASP ключ не виден

```bash
# Проверить модули
lsmod | grep vhci

# Проверить службу
sudo systemctl status usbhaspemul

# Проверить USB
lsusb | grep HASP

# Проверить Sentinel LDK
sudo systemctl status hasplmd aksusbd
sudo ss -tulpn | grep 1947

# Проверить доступность из контейнера
docker exec onec-server bash -c "timeout 2 bash -c 'cat < /dev/null > /dev/tcp/172.18.0.1/1947' && echo 'OK'"
```

### 1С не видит лицензии

```bash
# Проверить переменную окружения
docker exec onec-server env | grep HASP

# Проверить конфигурацию
docker exec onec-server cat /opt/1cv8/conf/nethasp.ini

# Перезапустить контейнер
docker-compose restart onec-server
```

### PostgreSQL недоступен

```bash
# Проверить контейнер
docker ps | grep postgres

# Проверить логи
docker logs postgres
```

## SSL (HTTPS)

Для настройки HTTPS:

1. Добавить сертификаты в контейнер
2. Обновить конфигурацию Apache
3. Перезапустить контейнер

## Системные требования

- Ubuntu 22.04 LTS
- Kernel 6.8+ (для HASP эмулятора)
- Docker & Docker Compose
- 4GB RAM минимум
- 20GB свободного места

## Документация

- [HASP Эмулятор](hasp-emulator/README.md) - установка и настройка
- [Формат ключей](hasp-emulator/docs/JSON_FORMAT.md) - создание JSON дампов
- [Список файлов](hasp-emulator/FILES.md) - описание компонентов

---

**Версия:** 1.0  
**Дата:** 2026-03-10  
**Система:** Ubuntu 22.04.5 LTS / Kernel 6.8.0-101
