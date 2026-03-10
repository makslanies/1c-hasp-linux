#!/bin/bash

# Автоматическая установка USB HASP эмулятора
# Ubuntu 22.04 / Kernel 6.8+

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║     Установка USB HASP Эмулятора для Ubuntu 22.04           ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo

# Проверка root
if [ "$EUID" -ne 0 ]; then 
    echo "❌ Запустите с sudo: sudo bash $0"
    exit 1
fi

# Проверка версии ядра
KERNEL_VERSION=$(uname -r | cut -d'-' -f1)
KERNEL_MAJOR=$(echo $KERNEL_VERSION | cut -d'.' -f1)
KERNEL_MINOR=$(echo $KERNEL_VERSION | cut -d'.' -f2)

echo "📋 Проверка системы..."
echo "   Ядро: $(uname -r)"

if [ "$KERNEL_MAJOR" -lt 6 ] || ([ "$KERNEL_MAJOR" -eq 6 ] && [ "$KERNEL_MINOR" -lt 8 ]); then
    echo "⚠️  Требуется kernel 6.8+, текущее: $KERNEL_VERSION"
    echo "   Установить HWE kernel? (y/n)"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        echo "📦 Установка HWE kernel..."
        apt update
        apt install -y linux-generic-hwe-22.04
        echo "✅ Kernel установлен. Перезагрузите систему: sudo reboot"
        exit 0
    else
        echo "❌ Установка прервана"
        exit 1
    fi
fi

# Установка зависимостей
echo "📦 Установка зависимостей..."
apt install -y build-essential libjansson-dev

# Установка модулей
echo "📦 Установка модулей ядра..."
mkdir -p /lib/modules/$(uname -r)/extra
cp "$SCRIPT_DIR/modules"/*.ko /lib/modules/$(uname -r)/extra/
depmod -a

# Загрузка модулей
echo "🔧 Загрузка модулей..."
modprobe usb_vhci_hcd
modprobe usb_vhci_iocifc

# Проверка модулей
if ! lsmod | grep -q usb_vhci_hcd; then
    echo "❌ Ошибка загрузки модулей"
    exit 1
fi

# Автозагрузка модулей
echo "usb_vhci_hcd" > /etc/modules-load.d/usb_vhci.conf
echo "usb_vhci_iocifc" >> /etc/modules-load.d/usb_vhci.conf

# Установка эмулятора
echo "📦 Установка эмулятора..."
cp "$SCRIPT_DIR/scripts/usbhasp" /usr/local/sbin/
chmod +x /usr/local/sbin/usbhasp

# Установка ключей
echo "🔑 Установка ключей..."
mkdir -p /etc/usbhaspkey
cp "$SCRIPT_DIR/keys"/*.json /etc/usbhaspkey/ 2>/dev/null || true
chmod 700 /etc/usbhaspkey
chmod 600 /etc/usbhaspkey/*.json 2>/dev/null || true

# Установка службы
echo "⚙️  Установка systemd службы..."
cp "$SCRIPT_DIR/systemd/usbhaspemul.service" /etc/systemd/system/
systemctl daemon-reload
systemctl enable usbhaspemul
systemctl start usbhaspemul

# Проверка
echo
echo "✅ Установка завершена!"
echo
echo "📋 Проверка:"
systemctl status usbhaspemul --no-pager | head -10
echo
lsusb | grep HASP || echo "⚠️  USB устройство не найдено (возможно нет ключей)"
echo
echo "📁 Ключи: /etc/usbhaspkey/"
echo "🔧 Служба: sudo systemctl status usbhaspemul"
echo "📖 Документация: $SCRIPT_DIR/README.md"
