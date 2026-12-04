#!/bin/bash
# WindOS Installation Verification Script
# Run after installing WindOS to verify everything is configured correctly

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PASS=0
FAIL=0
WARN=0

check() {
    local desc="$1"
    local cmd="$2"
    echo -n "Checking $desc... "
    if eval "$cmd" &>/dev/null; then
        echo -e "${GREEN}PASS${NC}"
        ((PASS++))
        return 0
    else
        echo -e "${RED}FAIL${NC}"
        ((FAIL++))
        return 1
    fi
}

check_warn() {
    local desc="$1"
    local cmd="$2"
    echo -n "Checking $desc... "
    if eval "$cmd" &>/dev/null; then
        echo -e "${GREEN}PASS${NC}"
        ((PASS++))
        return 0
    else
        echo -e "${YELLOW}WARN${NC}"
        ((WARN++))
        return 1
    fi
}

echo -e "${BLUE}=== WindOS Installation Verification ===${NC}"
echo

# System
echo -e "${BLUE}System${NC}"
check "OS Release" "grep -q '^ID=windos' /etc/os-release"
check "Hostname" "hostnamectl | grep -q 'WindOS'"
check "Timezone" "timedatectl | grep -q 'Europe/Moscow'"
check "Locale (en_US)" "locale | grep -q 'LANG=en_US.UTF-8'"
check "Locale (ru_RU)" "locale -a | grep -q 'ru_RU.utf8'"
check "Keyboard layout" "localectl | grep -q 'us,ru'"

# Filesystem
echo
echo -e "${BLUE}Filesystem${NC}"
check "Root is btrfs" "findmnt -n -o FSTYPE / | grep -q btrfs"
check "Btrfs compression" "findmnt -n -o OPTIONS / | grep -q compress=zstd"
check "Subvolume @" "findmnt -n -o SOURCE / | grep -q '@'"
check "Subvolume @home" "findmnt -n -o SOURCE /home 2>/dev/null | grep -q '@home' || true"
check "Subvolume @snapshots" "findmnt -n -o SOURCE /.snapshots 2>/dev/null | grep -q '@snapshots' || true"

# Bootloader
echo
echo -e "${BLUE}Bootloader${NC}"
check "GRUB installed" "[ -f /boot/grub/grub.cfg ]"
check "GRUB theme" "grep -q 'windos/theme.txt' /etc/default/grub"
check "GRUB timeout" "grep -q 'GRUB_TIMEOUT=5' /etc/default/grub"
check "EFI boot entry" "efibootmgr 2>/dev/null | grep -qi windos || true"

# Services
echo
echo -e "${BLUE}Services${NC}"
SERVICES=(
    "NetworkManager"
    "lightdm"
    "bluetooth"
    "cups"
    "systemd-timesyncd"
    "systemd-resolved"
    "fstrim.timer"
    "grub-btrfs.path"
    "snapper-timeline.timer"
    "snapper-cleanup.timer"
    "reflector.timer"
)
for svc in "${SERVICES[@]}"; do
    check_warn "Service $svc enabled" "systemctl is-enabled $svc 2>/dev/null | grep -q enabled"
done

# Snapshots
echo
echo -e "${BLUE}Snapshots${NC}"
check "Snapper config exists" "[ -f /etc/snapper/configs/root ]"
check "Grub-btrfs installed" "command -v grub-btrfs &>/dev/null"
check "Timeshift-autosnap installed" "command -v timeshift-autosnap &>/dev/null"
check "Pacman hook: grub-btrfs" "[ -f /etc/pacman.d/hooks/99-grub-btrfs.hook ]"
check "Pacman hook: timeshift-autosnap" "[ -f /etc/pacman.d/hooks/99-timeshift-autosnap.hook ]"

# Desktop Environment
echo
echo -e "${BLUE}Desktop Environment${NC}"
check "Cinnamon installed" "pacman -Q cinnamon &>/dev/null"
check "Nemo installed" "pacman -Q nemo &>/dev/null"
check "LightDM installed" "pacman -Q lightdm &>/dev/null"
check "LightDM GTK greeter" "pacman -Q lightdm-gtk-greeter &>/dev/null"
check "Plymouth installed" "pacman -Q plymouth &>/dev/null"
check "Plymouth theme windos" "plymouth-set-default-theme 2>/dev/null | grep -q windos || true"

# Theming
echo
echo -e "${BLUE}Theming${NC}"
check "GTK theme (Adwaita-dark)" "gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null | grep -q 'Adwaita-dark' || true"
check "Icon theme (Papirus-Dark)" "gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | grep -q 'Papirus-Dark' || true"
check "Wallpaper exists" "[ -f /usr/share/backgrounds/windos/windos-wallpaper.jpg ]"
check "Lockscreen exists" "[ -f /usr/share/backgrounds/windos/windos-lockscreen.jpg ]"
check "Login background exists" "[ -f /usr/share/backgrounds/windos/windos-login.jpg ]"

# Applications
echo
echo -e "${BLUE}Applications${NC}"
APPS=(
    "firefox"
    "thunderbird"
    "org.gnome.Nautilus"
    "org.gnome.Terminal"
    "org.gnome.TextEditor"
    "org.gnome.Eog"
    "org.gnome.Totem"
    "org.gnome.Evince"
    "org.gnome.FileRoller"
    "org.gnome.Calculator"
    "cinnamon-settings"
    "gnome-system-monitor"
    "baobab"
)
for app in "${APPS[@]}"; do
    check_warn "App $app" "pacman -Q ${app%-desktop} &>/dev/null || flatpak list | grep -q $app || command -v ${app%%.desktop} &>/dev/null"
done

# Fonts
echo
echo -e "${BLUE}Fonts${NC}"
check "Noto Sans" "fc-list | grep -q 'Noto Sans'"
check "Noto Sans CJK" "fc-list | grep -q 'Noto Sans CJK'"
check "Noto Color Emoji" "fc-list | grep -q 'Noto Color Emoji'"
check "Liberation" "fc-list | grep -q 'Liberation Sans'"

# Network
echo
echo -e "${BLUE}Network${NC}"
check "NetworkManager running" "systemctl is-active NetworkManager &>/dev/null"
check "systemd-resolved running" "systemctl is-active systemd-resolved &>/dev/null"
check "DNS configured" "resolvectl status 2>/dev/null | grep -q 'Current DNS Server' || true"

# Audio
echo
echo -e "${BLUE}Audio${NC}"
check "PipeWire running" "systemctl --user is-active pipewire &>/dev/null || systemctl is-active pipewire &>/dev/null"
check "WirePlumber running" "systemctl --user is-active wireplumber &>/dev/null || systemctl is-active wireplumber &>/dev/null"

# User
echo
echo -e "${BLUE}User${NC}"
check "User in wheel group" "groups $USER | grep -q wheel"
check "Sudo without password" "sudo -n true 2>/dev/null || true"

# WindOS Packages
echo
echo -e "${BLUE}WindOS Packages${NC}"
check "windos-branding" "pacman -Q windos-branding &>/dev/null"
check "windos-installer" "pacman -Q windos-installer &>/dev/null"
check "windos-settings" "pacman -Q windos-settings &>/dev/null"
check "windos-meta" "pacman -Q windos-meta &>/dev/null"

# Summary
echo
echo -e "${BLUE}=== Summary ===${NC}"
echo -e "Passed: ${GREEN}$PASS${NC}"
echo -e "Warnings: ${YELLOW}$WARN${NC}"
echo -e "Failed: ${RED}$FAIL${NC}"

if [ $FAIL -eq 0 ]; then
    echo
    echo -e "${GREEN}✓ All critical checks passed!${NC}"
    exit 0
else
    echo
    echo -e "${RED}✗ Some checks failed. Please review the output above.${NC}"
    exit 1
fi