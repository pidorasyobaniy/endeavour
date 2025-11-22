#!/usr/bin/env bash
# prepare-nvme.sh
# Проверка и подготовка NVMe диска для записи образа
# Использовать с осторожностью — все данные на диске будут удалены!

set -euo pipefail
IFS=$'\n\t'

DEVICE="/dev/nvme0n1"

info() { echo -e "\033[1;34m[INFO]\033[0m $*"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m $*"; }
err() { echo -e "\033[1;31m[ERROR]\033[0m $*"; exit 1; }

# Проверка прав
if [[ $EUID -ne 0 ]]; then
    err "Скрипт нужно запускать с root"
fi

# Проверка, что диск существует
if [ ! -b "$DEVICE" ]; then
    err "Устройство $DEVICE не найдено"
fi

# Показываем текущие разделы
info "Текущие разделы на $DEVICE:"
lsblk "$DEVICE"

# Подтверждение удаления
read -rp "Все данные на $DEVICE будут удалены! Продолжить? (yes/NO): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
    err "Операция отменена"
fi

# Удаляем все разделы и таблицу разделов
info "Удаляю старую таблицу разделов..."
wipefs -a "$DEVICE"

# Создаем новую GPT таблицу разделов
info "Создаю новую GPT таблицу разделов..."
parted -s "$DEVICE" mklabel gpt

# Создаем новый основной раздел на весь диск
info "Создаю основной раздел на весь диск..."
parted -s "$DEVICE" mkpart primary 0% 100%

# Форматируем раздел в ext4 (можно изменить)
PART="${DEVICE}p1"
info "Форматирую $PART в ext4..."
mkfs.ext4 -F "$PART"

# Монтируем временно для проверки
MOUNT_POINT="/mnt/nvme_check"
mkdir -p "$MOUNT_POINT"
mount "$PART" "$MOUNT_POINT"

info "Диск $DEVICE подготовлен и смонтирован в $MOUNT_POINT"
lsblk "$DEVICE"

# После проверки можно размонтировать
echo "Для размонтирования: sudo umount $MOUNT_POINT"

info "Готово!"
