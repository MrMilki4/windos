#!/bin/bash
# WindOS Package Builder
# Builds all windos-* packages and creates a local repository
# Run from the WindOS root directory

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WINDOS_ROOT="$(dirname "$SCRIPT_DIR")"
REPO_DIR="$WINDOS_ROOT/repo"
REPO_NAME="windos"

echo -e "${BLUE}=== WindOS Package Builder ===${NC}"
echo "Repository: $REPO_DIR"
echo

# Clean and create repo directory
rm -rf "$REPO_DIR"
mkdir -p "$REPO_DIR"

# Packages to build in order (dependencies first)
PACKAGES=(
    "windos-branding"
    "windos-settings"
    "windos-installer"
    "windos-meta"
)

# Check for required tools
if ! command -v makepkg &> /dev/null; then
    echo -e "${RED}makepkg not found! Install base-devel${NC}"
    exit 1
fi

if ! command -v repo-add &> /dev/null; then
    echo -e "${RED}repo-add not found! Install pacman${NC}"
    exit 1
fi

# Build each package
for pkg in "${PACKAGES[@]}"; do
    PKG_DIR="$SCRIPT_DIR/$pkg"
    if [ ! -d "$PKG_DIR" ]; then
        echo -e "${YELLOW}Skipping $pkg (directory not found)${NC}"
        continue
    fi

    if [ ! -f "$PKG_DIR/PKGBUILD" ]; then
        echo -e "${YELLOW}Skipping $pkg (PKGBUILD not found)${NC}"
        continue
    fi

    echo -e "${GREEN}Building $pkg...${NC}"
    cd "$PKG_DIR"

    # Clean previous build
    rm -rf pkg src *.pkg.tar.zst *.pkg.tar.xz *.log

    # Build package
    if makepkg -sf --noconfirm; then
        echo -e "${GREEN}✓ $pkg built successfully${NC}"

        # Move packages to repo
        for f in *.pkg.tar.zst *.pkg.tar.xz; do
            if [ -f "$f" ]; then
                mv "$f" "$REPO_DIR/"
            fi
        done
    else
        echo -e "${RED}✗ Failed to build $pkg${NC}"
        exit 1
    fi
done

# Create repository database
echo -e "${BLUE}Creating repository database...${NC}"
cd "$REPO_DIR"
repo-add "$REPO_NAME.db.tar.gz" *.pkg.tar.zst 2>/dev/null || repo-add "$REPO_NAME.db.tar.gz" *.pkg.tar.xz

# Sign if GPG key available
if command -v gpg &> /dev/null && gpg --list-secret-keys | grep -q "sec"; then
    echo -e "${BLUE}Signing repository...${NC}"
    gpg --detach-sign --use-agent "$REPO_NAME.db.tar.gz"
    gpg --detach-sign --use-agent "$REPO_NAME.files.tar.gz"
fi

echo
echo -e "${GREEN}=== Repository Created ===${NC}"
echo "Location: $REPO_DIR"
echo
ls -la "$REPO_DIR"
echo
echo "To use this repository, add to /etc/pacman.conf:"
echo "[$REPO_NAME]"
echo "Server = file://$REPO_DIR"
echo "SigLevel = Optional TrustAll"
echo
echo "Or serve via web server and use:"
echo "Server = https://your-domain.com/\$arch"