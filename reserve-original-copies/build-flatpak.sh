#!/usr/bin/env bash
set -euo pipefail

# ──────────────────────────────────────────────────────────────────────────────
#  Sublime Text 4 Flatpak Build Script – Fixed & Reliable (2026)
# ──────────────────────────────────────────────────────────────────────────────

MANIFEST="com.sublimetext.four.yml"
BUILD_DIR="build-dir"
REPO_DIR="repo-dir"
BUNDLE_FILE="com.sublimetext.four.flatpak"
TARBALL_URL="https://download.sublimetext.com/sublime_text_build_4200_x64.tar.xz"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}Sublime Text 4 Flatpak Build Script${NC}"
echo "Current time: $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo ""

# 1. Check for flatpak-builder
command -v flatpak-builder >/dev/null 2>&1 || {
    echo -e "${RED}Error: flatpak-builder not found${NC}"
    echo "Install it: flatpak install flathub org.flatpak.Builder"
    exit 1
}

# 2. Check for stdbuf (for live output)
if command -v stdbuf >/dev/null 2>&1; then
    STDBUF="stdbuf -oL -eL"
else
    echo -e "${YELLOW}Warning: stdbuf not found – output may appear delayed${NC}"
    echo "You can install coreutils to fix this (apt/dnf/pacman install coreutils)"
    STDBUF=""
fi

# 3. Check runtimes
echo "→ Checking required runtimes..."
if ! flatpak list | grep -q "org.freedesktop.Platform.*25.08"; then
    echo -e "${YELLOW}Runtimes missing – installing them now (recommended)${NC}"
    flatpak install --assumeyes flathub \
        org.freedesktop.Platform//25.08 \
        org.freedesktop.Sdk//25.08 || {
            echo -e "${RED}Runtime installation failed${NC}"
            exit 1
        }
    echo -e "${GREEN}Runtimes installed.${NC}"
else
    echo -e "${GREEN}Runtimes already present.${NC}"
fi

# 4. Clean previous artifacts
echo "→ Cleaning previous build artifacts..."
rm -rf "$BUILD_DIR" "$REPO_DIR" 2>/dev/null || true

# 5. Build with live output
echo ""
echo -e "${YELLOW}Starting build...${NC}"
echo "  → You should see progress lines soon (Downloading sources, etc.)"
echo "  → Full log saved to: build-log.txt"
echo ""

# Run flatpak-builder with optional stdbuf + tee
$STDBUF flatpak-builder \
    --force-clean \
    --disable-cache \
    --verbose \
    --repo="$REPO_DIR" \
    "$BUILD_DIR" \
    "$MANIFEST" 2>&1 | tee build-log.txt

if [ ${PIPESTATUS[0]} -ne 0 ]; then
    echo -e "${RED}Build failed${NC}"
    echo "Last 20 lines of log:"
    tail -n 20 build-log.txt
    exit 1
fi

echo -e "${GREEN}Build completed successfully.${NC}"

# 6. Create installable bundle
echo ""
echo "→ Creating installable .flatpak bundle..."
flatpak build-bundle \
    --runtime-repo=https://flathub.org/repo/flathub.flatpakrepo \
    "$REPO_DIR" \
    "$BUNDLE_FILE" \
    com.sublimetext.four

if [ $? -ne 0 ]; then
    echo -e "${RED}Bundle creation failed${NC}"
    exit 1
fi

echo -e "${GREEN}Success!${NC}"
echo "Installable file created: $BUNDLE_FILE"
ls -lh "$BUNDLE_FILE"
echo ""
echo "To install:"
echo "  flatpak install --user ./$BUNDLE_FILE"
echo "To run:"
echo "  flatpak run com.sublimetext.four"