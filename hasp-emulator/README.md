# USB HASP Эмулятор для Ubuntu 22.04 / Kernel 6.8

Полный комплект для развертывания USB HASP эмулятора на Ubuntu 22.04 с ядром 6.8.

## Содержимое

```
hasp-emulator/
├── modules/           # Модули ядра vhci_hcd
├── keys/              # JSON дампы ключей
├── scripts/           # Исполняемый файл usbhasp
├── systemd/           # Systemd служба
├── docs/              # Документация
└── README.md          # Этот файл
```

## Требования

- Ubuntu 22.04 LTS
- Kernel 6.8.0 или выше (HWE kernel)
- Root доступ

## Быстрая установка

```bash
cd hasp-emulator
sudo bash docs/install.sh
```

Скрипт установки автоматически:
- проверит версию ядра (`6.8+`);
- при несовпадении предкомпилированных `.ko` с текущим ядром установит `linux-headers-$(uname -r)` + `gcc-12` и пересоберёт `usb-vhci-hcd` / `usb-vhci-iocifc` из исходников;
- при отсутствии `libusb_vhci.so.0` соберёт и установит библиотеку `libusb_vhci`.

> Эмулятор можно установить как на сервере с 1С, так и на **удалённом компьютере** в сети, подключив сервер 1С к нему по порту `1947` через `HASP_REALTIME_SERVER` / `nethasp.ini` (см. корневой `README.md`).

## Ручная установка

### 1. Обновление ядра (если kernel < 6.8)

```bash
sudo apt update
sudo apt install -y linux-generic-hwe-22.04
sudo reboot
```

После перезагрузки проверить:
```bash
uname -r  # должно быть 6.8.0-xxx
```

### 2. Установка зависимостей

```bash
sudo apt install -y build-essential libjansson-dev
```

### 3. Установка модулей ядра

```bash
sudo mkdir -p /lib/modules/$(uname -r)/extra
sudo cp modules/*.ko /lib/modules/$(uname -r)/extra/
sudo depmod -a
```

Загрузка модулей:
```bash
sudo modprobe usb_vhci_hcd
sudo modprobe usb_vhci_iocifc
```

Проверка:
```bash
lsmod | grep vhci
ls -la /dev/usb-vhci
```

### 4. Установка эмулятора

```bash
sudo cp scripts/usbhasp /usr/local/sbin/
sudo chmod +x /usr/local/sbin/usbhasp
```

### 5. Установка ключей

```bash
sudo mkdir -p /etc/usbhaspkey
sudo cp keys/*.json /etc/usbhaspkey/
sudo chmod 600 /etc/usbhaspkey/*.json
```

### 6. Установка службы

```bash
sudo cp systemd/usbhaspemul.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable usbhaspemul
sudo systemctl start usbhaspemul
```

### 7. Проверка работы

```bash
sudo systemctl status usbhaspemul
lsusb | grep HASP
```

Должно быть:
```
Bus 00X Device 00X: ID 0529:0001 Aladdin Knowledge Systems HASP copy protection dongle
```

## Автозагрузка модулей

Для автоматической загрузки модулей при старте системы:

```bash
echo "usb_vhci_hcd" | sudo tee /etc/modules-load.d/usb_vhci.conf
echo "usb_vhci_iocifc" | sudo tee -a /etc/modules-load.d/usb_vhci.conf
```

## Добавление новых ключей

### Формат JSON

```json
{
  "HASP Key": {
    "Name": "Название ключа",
    "Created": "01.01.2005 00:00",
    "Password": "0x5b8b3293",
    "Type": "0x0A",
    "Memory": "0x04",
    "SN": "0x5b8b3293",
    "Option": "0x...",
    "SecTable": "0x...",
    "NetMemory": "0x...",
    "Data": "0x...",
    "EDStruct": "0x..."
  }
}
```

### Добавление ключа

1. Создать файл `новый_ключ.json` с правильным форматом
2. Скопировать в `/etc/usbhaspkey/`
3. Перезапустить службу:
   ```bash
   sudo systemctl restart usbhaspemul
   ```

## Конвертация из Windows реестра

Если у вас есть дамп из Windows реестра (REGEDIT4), используйте скрипт:

```bash
bash docs/convert-reg-to-json.sh windows_dump.reg output.json
```

## Управление службой

```bash
# Запуск
sudo systemctl start usbhaspemul

# Остановка
sudo systemctl stop usbhaspemul

# Перезапуск
sudo systemctl restart usbhaspemul

# Статус
sudo systemctl status usbhaspemul

# Логи
sudo journalctl -u usbhaspemul -f
```

## Удаление

```bash
sudo systemctl stop usbhaspemul
sudo systemctl disable usbhaspemul
sudo rm /etc/systemd/system/usbhaspemul.service
sudo rm /usr/local/sbin/usbhasp
sudo rm -rf /etc/usbhaspkey
sudo rmmod usb_vhci_iocifc usb_vhci_hcd
sudo rm /lib/modules/$(uname -r)/extra/usb-vhci-*.ko
sudo depmod -a
```

## Troubleshooting

### Модули не загружаются

```bash
# Проверить версию ядра
uname -r

# Должно быть 6.8.0 или выше
# Если нет - обновить ядро (см. раздел 1)

# Проверить наличие модулей
ls -la /lib/modules/$(uname -r)/extra/

# Проверить dmesg на ошибки
sudo dmesg | tail -20
```

### Служба не запускается

```bash
# Проверить логи
sudo journalctl -u usbhaspemul -n 50

# Проверить формат JSON
cat /etc/usbhaspkey/*.json | jq .

# Запустить вручную для отладки
sudo /usr/local/sbin/usbhasp /etc/usbhaspkey/*.json
```

### USB устройство не видно

```bash
# Проверить модули
lsmod | grep vhci

# Проверить устройство
ls -la /dev/usb-vhci

# Проверить USB
lsusb
```

## Интеграция с 1С

После успешного запуска эмулятора:

1. Ключ виден как физическое USB устройство
2. 1С автоматически обнаружит его при запуске
3. Никаких дополнительных настроек не требуется

Для проверки в 1С:
- Запустить 1С:Предприятие
- Проверить доступные лицензии в меню "Справка" → "О программе"

## Технические детали

### Компоненты

- **usb_vhci_hcd** - виртуальный USB host controller driver
- **usb_vhci_iocifc** - интерфейс управления для vhci
- **usbhasp** - эмулятор HASP ключей
- **libusb_vhci** - библиотека для работы с vhci (встроена в usbhasp)

### Патчи для kernel 6.8

Модули были скомпилированы с патчами:
- Удалена строка `.owner = THIS_MODULE` (несовместима с kernel 6.x)
- Заменены `__put_user` на `put_user`

### Исходники

- vhci_hcd: https://github.com/linuxbuh/vhci_hcd
- UsbHasp: https://github.com/sam88651/UsbHasp

## Лицензия и отказ от ответственности

Материалы и подход, описанные в данном разделе, предназначены **исключительно для исследовательских, образовательных и тестовых целей** (а также для легального использования с собственными лицензиями).
Использование эмулятора для обхода защиты программного обеспечения является незаконным. Автор **снимает с себя всякую ответственность** за любой ущерб, нарушение лицензионных соглашений и любые правовые последствия, связанные с использованием данных материалов.

## Поддержка

При возникновении проблем:
1. Проверьте версию ядра: `uname -r`
2. Проверьте логи: `sudo journalctl -u usbhaspemul -n 100`
3. Проверьте модули: `lsmod | grep vhci`
4. Проверьте USB: `lsusb | grep HASP`

---

**Дата создания:** 2026-03-10  
**Версия ядра:** 6.8.0-101-generic  
**Система:** Ubuntu 22.04.5 LTS
