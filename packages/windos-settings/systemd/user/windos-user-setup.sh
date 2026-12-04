#!/bin/bash
# WindOS User Session Setup
# Runs once per user on first login
# Author: WindOS Team

set -euo pipefail

USER_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
MARKER_FILE="$USER_CONFIG_DIR/windos-user-setup-done"

# Exit if already done
if [ -f "$MARKER_FILE" ]; then
    exit 0
fi

mkdir -p "$USER_CONFIG_DIR"

# 1. Set up GTK theme preference
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita' 2>/dev/null || true
gsettings set org.gnome.desktop.interface font-name 'Noto Sans 10' 2>/dev/null || true
gsettings set org.gnome.desktop.interface monospace-font-name 'Monospace 10' 2>/dev/null || true
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true

# 2. Set up Cinnamon specific settings
gsettings set org.cinnamon.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
gsettings set org.cinnamon.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
gsettings set org.cinnamon.desktop.wm.preferences theme 'Adwaita-dark' 2>/dev/null || true
gsettings set org.cinnamon.desktop.background picture-uri "file:///usr/share/backgrounds/windos/windos-wallpaper.jpg" 2>/dev/null || true
gsettings set org.cinnamon.desktop.background picture-uri-dark "file:///usr/share/backgrounds/windos/windos-wallpaper.jpg" 2>/dev/null || true

# 3. Configure terminal
PROFILE_ID=$(gsettings get org.gnome.Terminal.ProfilesList default 2>/dev/null | tr -d "'" || echo "b1dcc9dd-5262-4d8d-a863-c897e6d979b9")
if [ -n "$PROFILE_ID" ]; then
    gsettings set "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/" use-theme-colors false 2>/dev/null || true
    gsettings set "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/" use-theme-background false 2>/dev/null || true
    gsettings set "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/" background-color '#1e1e2e' 2>/dev/null || true
    gsettings set "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/" foreground-color '#cdd6f4' 2>/dev/null || true
    gsettings set "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/" palette "['#1e1e2e', '#f38ba8', '#a6e3a1', '#f9e2af', '#89b4fa', '#f5c2e7', '#94e2d5', '#bac2de', '#6c7086', '#f38ba8', '#a6e3a1', '#f9e2af', '#89b4fa', '#f5c2e7', '#94e2d5', '#cdd6f4']" 2>/dev/null || true
    gsettings set "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/" font 'Monospace 11' 2>/dev/null || true
fi

# 4. Set up Nemo (file manager) preferences
gsettings set org.nemo.preferences default-folder-viewer 'icon-view' 2>/dev/null || true
gsettings set org.nemo.preferences show-hidden-files false 2>/dev/null || true
gsettings set org.nemo.desktop show-desktop-icons true 2>/dev/null || true
gsettings set org.nemo.desktop computer-icon-visible false 2>/dev/null || true
gsettings set org.nemo.desktop home-icon-visible false 2>/dev/null || true
gsettings set org.nemo.desktop network-icon-visible false 2>/dev/null || true
gsettings set org.nemo.desktop trash-icon-visible true 2>/dev/null || true
gsettings set org.nemo.desktop volumes-visible true 2>/dev/null || true

# 5. Create user directories
xdg-user-dirs-update 2>/dev/null || true

# 6. Configure Firefox (if installed) - set WindOS homepage
if command -v firefox &>/dev/null; then
    FIREFOX_PREFS="$HOME/.mozilla/firefox"
    if [ -d "$FIREFOX_PREFS" ]; then
        PROFILE_DIR=$(find "$FIREFOX_PREFS" -maxdepth 1 -name "*.default*" -type d | head -1)
        if [ -n "$PROFILE_DIR" ]; then
            cat > "$PROFILE_DIR/user.js" << 'EOF'
// WindOS Firefox preferences
user_pref("browser.startup.homepage", "https://windos.example.com");
user_pref("browser.newtabpage.enabled", false);
user_pref("browser.newtabpage.activity-stream.enabled", false);
user_pref("browser.search.region", "RU");
user_pref("browser.search.countryCode", "RU");
user_pref("intl.accept_languages", "ru-RU,ru,en-US,en");
user_pref("layout.css.prefers-color-scheme.content-override", 1);
EOF
        fi
    fi
fi

# 7. Mark as done
touch "$MARKER_FILE"

echo "WindOS user setup complete for $(whoami)"