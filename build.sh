#!/bin/bash
# WindOS Build Script
# Запуск: ./build.sh
# Требования: mkosi >= 20, systemd, root (или podman/docker)

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=== WindOS ISO Builder ===${NC}"
echo

# Проверка mkosi
if ! command -v mkosi &> /dev/null; then
    echo -e "${RED}mkosi не найден!${NC}"
    echo "Установите: sudo pacman -S mkosi  (Arch)"
    echo "         или: sudo apt install mkosi  (Debian/Ubuntu)"
    echo "         или: pipx install mkosi"
    exit 1
fi

MKOSI_VERSION=$(mkosi --version | head -1 | grep -oE '[0-9]+' | head -1)
if [ "$MKOSI_VERSION" -lt 20 ]; then
    echo -e "${YELLOW}Предупреждение: mkosi версии $MKOSI_VERSION, рекомендуется >= 20${NC}"
fi

# Проверка прав
if [ "$EUID" -ne 0 ] && ! groups | grep -qE '(docker|podman|wheel)'; then
    echo -e "${YELLOW}mkosi требует root или docker/podman.${NC}"
    echo "Запустите: sudo ./build.sh"
    echo "Или добавьте пользователя в группу docker/podman"
    exit 1
fi

# Очистка старых сборок
echo -e "${BLUE}Очистка старых артефактов...${NC}"
rm -f windos-live.iso windos-live.iso.sig
rm -rf /var/tmp/mkosi-*

# Сборка
echo -e "${GREEN}Начинаем сборку WindOS Live ISO...${NC}"
echo "Это займёт 10-30 минут в зависимости от скорости интернета и CPU."
echo

# Варианты запуска:
# 1. Нативный (требует root и systemd)
# 2. В podman (рекомендую для CI и не-root)
# 3. В docker

if command -v podman &> /dev/null && [ "$EUID" -ne 0 ]; then
    echo -e "${BLUE}Используем podman (без root)...${NC}"
    mkosi --force --with-network --with-build-script=mkosi.build
elif command -v docker &> /dev/null && [ "$EUID" -ne 0 ]; then
    echo -e "${BLUE}Используем docker...${NC}"
    mkosi --force --with-network --with-build-script=mkosi.build --tool=docker
else
    echo -e "${BLUE}Нативная сборка (требует root)...${NC}"
    mkosi --force --with-network --with-build-script=mkosi.build
fi

# Проверка результата
if [ -f "windos-live.iso" ]; then
    SIZE=$(du -h windos-live.iso | cut -f1)
    echo
    echo -e "${GREEN}✓ Сборка завершена успешно!${NC}"
    echo -e "Образ: ${BLUE}windos-live.iso${NC} (${SIZE})"
    echo
    echo "Тестирование в QEMU:"
    echo "  qemu-system-x86_64 -m 4G -enable-kvm -cdrom windos-live.iso"
    echo
    echo "Запись на флешку:"
    echo "  sudo dd if=windos-live.iso of=/dev/sdX bs=4M status=progress && sync"
    echo
    echo "Ventoy: просто скопируйте .iso на флешку с Ventoy"
else
    echo -e "${RED}✗ Ошибка: ISO не создан${NC}"
    exit 1
fi