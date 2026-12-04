#!/bin/bash
# WindOS First Boot Setup Script
# Runs once after installation to configure hardware-specific settings
# Author: WindOS Team

set -euo pipefail

LOG="/var/log/windos-firstboot.log"
exec > >(tee -a "$LOG") 2>&1

echo "=== WindOS First Boot Setup ==="
echo "Started at: $(date)"

# 1. Detect hardware and install appropriate drivers
echo "Detecting hardware..."

# CPU microcode
if lscpu | grep -q "GenuineIntel"; then
    echo "Intel CPU detected, ensuring intel-ucode is installed..."
    pacman -S --noconfirm --needed intel-ucode 2>/dev/null || true
elif lscpu | grep -q "AuthenticAMD"; then
    echo "AMD CPU detected, ensuring amd-ucode is installed..."
    pacman -S --noconfirm --needed amd-ucode 2>/dev/null || true
fi

# GPU drivers
if lspci | grep -i "vga\|3d\|display" | grep -qi "nvidia"; then
    echo "NVIDIA GPU detected..."
    # Check if nvidia package is installed
    if ! pacman -Q nvidia &>/dev/null && ! pacman -Q nvidia-dkms &>/dev/null; then
        echo "Installing NVIDIA drivers..."
        pacman -S --noconfirm --needed nvidia nvidia-utils nvidia-settings 2>/dev/null || true
        # Enable nvidia modeset
        if ! grep -q "nvidia-drm.modeset=1" /etc/default/grub 2>/dev/null; then
            sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="/GRUB_CMDLINE_LINUX_DEFAULT="nvidia-drm.modeset=1 /' /etc/default/grub
            grub-mkconfig -o /boot/grub/grub.cfg
        fi
    fi
elif lspci | grep -i "vga\|3d\|display" | grep -qi "amd\|ati"; then
    echo "AMD GPU detected, ensuring mesa is installed..."
    pacman -S --noconfirm --needed mesa vulkan-radeon lib32-mesa lib32-vulkan-radeon 2>/dev/null || true
elif lspci | grep -i "vga\|3d\|display" | grep -qi "intel"; then
    echo "Intel GPU detected, ensuring mesa is installed..."
    pacman -S --noconfirm --needed mesa vulkan-intel lib32-mesa lib32-vulkan-intel 2>/dev/null || true
fi

# Virtualization detection
if systemd-detect-virt -q; then
    VIRT=$(systemd-detect-virt)
    echo "Virtualization detected: $VIRT"
    case "$VIRT" in
        kvm|qemu)
            pacman -S --noconfirm --needed qemu-guest-agent spice-vdagent 2>/dev/null || true
            systemctl enable qemu-guest-agent 2>/dev/null || true
            systemctl enable spice-vdagentd 2>/dev/null || true
            ;;
        vmware)
            pacman -S --noconfirm --needed open-vm-tools 2>/dev/null || true
            systemctl enable vmtoolsd 2>/dev/null || true
            systemctl enable vmware-vmblock-fuse 2>/dev/null || true
            ;;
        virtualbox)
            pacman -S --noconfirm --needed virtualbox-guest-utils 2>/dev/null || true
            systemctl enable vboxservice 2>/dev/null || true
            ;;
    esac
fi

# 2. Update mirrorlist with reflector
echo "Updating mirrorlist..."
reflector --country Russia,Germany,France,Netherlands --protocol https --latest 20 --sort rate --save /etc/pacman.d/mirrorlist 2>/dev/null || true

# 3. Regenerate initramfs
echo "Regenerating initramfs..."
mkinitcpio -P 2>/dev/null || true

# 4. Update GRUB
echo "Updating GRUB..."
grub-mkconfig -o /boot/grub/grub.cfg 2>/dev/null || true

# 5. Set up snapper for root
echo "Configuring snapper..."
if [ ! -f /etc/snapper/configs/root ]; then
    snapper -c root create-config / 2>/dev/null || true
fi

# 6. Create initial snapshot
echo "Creating initial snapshot..."
snapper -c root create --description "WindOS: post-install initial snapshot" --cleanup-algorithm number 2>/dev/null || true

# 6. Update font cache
echo "Updating font cache..."
fc-cache -f 2>/dev/null || true

# 7. Update desktop database
echo "Updating desktop database..."
update-desktop-database /usr/share/applications 2>/dev/null || true

# 8. Update MIME database
echo "Updating MIME database..."
update-mime-database /usr/share/mime 2>/dev/null || true

# 9. Update icon cache
echo "Updating icon cache..."
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
gtk-update-icon-cache -f /usr/share/icons/Papirus-Dark 2>/dev/null || true
gtk-update-icon-cache -f /usr/share/icons/windos 2>/dev/null || true

# 10. Set up systemd-oomd if not configured
if [ ! -f /etc/systemd/oomd.conf.d/windos.conf ]; then
    mkdir -p /etc/systemd/oomd.conf.d
    cat > /etc/systemd/oomd.conf.d/windos.conf << 'EOF'
[OOMD]
DefaultMemoryPressureLimit=50%
DefaultMemoryPressureDurationSec=20s
ManagedOOMMemoryPressureLimit=90%
ManagedOOMMemoryPressureDurationSec=5s
EOF
fi

# 11. Configure zram if not present
if [ ! -f /etc/systemd/zram-generator.conf ]; then
    cat > /etc/systemd/zram-generator.conf << 'EOF'
[zram0]
zram-size = min(ram / 2, 4096)
compression-algorithm = zstd
EOF
fi

# 12. Mark first boot as done
touch /etc/windos-firstboot-done

echo "=== WindOS First Boot Setup Complete ==="
echo "Finished at: $(date)"