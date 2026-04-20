#!/usr/bin/env bash
# install.sh — Installer for DolphinTabSwitcher
# Usage:
#   bash install.sh            install
#   bash install.sh --uninstall   remove (or use the standalone uninstall.sh)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTUAL_HOME="$(eval echo ~)"

# ── Config reader ───────────────────────────────────────────────────────────────
CONFIG_FILE="$SCRIPT_DIR/config.conf"
INSTALLED_CONFIG="$ACTUAL_HOME/.config/dolphin-tab-switcher.conf"

# read_config KEY DEFAULT — print the value for KEY from config.conf, or DEFAULT
read_config() {
    local key="$1" default="$2" val
    val=$(grep "^${key}=" "$CONFIG_FILE" 2>/dev/null | head -1 | cut -d= -f2-)
    if [[ -n "$val" ]]; then
        echo "$val"
    else
        echo "$default"
    fi
}

SHORTCUT="$(read_config SHORTCUT 'Meta+Alt+T')"
INSTALL_DIR="$(read_config INSTALL_DIR '~/.local/bin')"
INSTALL_DIR="${INSTALL_DIR/#\~/$ACTUAL_HOME}"   # expand leading ~

BIN_TARGET="$INSTALL_DIR/dolphin-tab-switcher"
DESKTOP_TARGET="$ACTUAL_HOME/.local/share/applications/dolphin-tab-switcher.desktop"
SERVICEMENU_TARGET="$ACTUAL_HOME/.local/share/kio/servicemenus/dolphin-tab-switcher.desktop"
ROFI_THEME="$ACTUAL_HOME/.local/share/rofi/themes/kde-dolphin.rasi"
KGLOBALSHORTCUTSRC="$ACTUAL_HOME/.config/kglobalshortcutsrc"

# ── Colours ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
ok()   { echo -e "${GREEN}  ✓${NC}  $*"; }
warn() { echo -e "${YELLOW}  !${NC}  $*"; }
err()  { echo -e "${RED}  ✗${NC}  $*"; }

# ── Uninstall ─────────────────────────────────────────────────────────────────
if [[ "${1:-}" == "--uninstall" ]]; then
    exec bash "$(dirname "${BASH_SOURCE[0]}")/uninstall.sh" "${@:2}"
fi

# ── Install ───────────────────────────────────────────────────────────────────
echo "Installing DolphinTabSwitcher…"
echo ""

# ── Dependency check ─────────────────────────────────────────────────────────
echo "Checking dependencies…"
missing=()
for cmd in python3 rofi qdbus6 dbus-send notify-send; do
    if command -v "$cmd" &>/dev/null; then
        ok "$cmd"
    else
        err "$cmd  (NOT FOUND)"
        missing+=("$cmd")
    fi
done

# Python version check (need 3.10+ for walrus operator + str|None syntax)
if command -v python3 &>/dev/null; then
    py_ver=$(python3 -c 'import sys; print(sys.version_info[:2])')
    if python3 -c 'import sys; assert sys.version_info >= (3,10)' 2>/dev/null; then
        ok "python3 ≥ 3.10"
    else
        err "python3 version is $py_ver — need 3.10+"
        missing+=("python3>=3.10")
    fi
fi

if [[ ${#missing[@]} -gt 0 ]]; then
    echo ""
    err "Missing dependencies: ${missing[*]}"
    echo "  Install rofi:          sudo pacman -S rofi  (Arch) | sudo apt install rofi  (Debian/Ubuntu)"
    echo "  Install qdbus6:        sudo pacman -S qt6-tools | sudo apt install qt6-tools-dev"
    echo "  Install notify-send:   sudo pacman -S libnotify | sudo apt install libnotify-bin"
    exit 1
fi

echo ""
echo "Creating directories…"
mkdir -p "$INSTALL_DIR"
mkdir -p "$ACTUAL_HOME/.local/share/applications"
mkdir -p "$ACTUAL_HOME/.local/share/kio/servicemenus"
mkdir -p "$ACTUAL_HOME/.local/share/rofi/themes"

# ── Main script ───────────────────────────────────────────────────────────────
echo ""
echo "Installing script…"
cp "$SCRIPT_DIR/src/dolphin-tab-switcher" "$BIN_TARGET"
chmod +x "$BIN_TARGET"
ok "Installed $BIN_TARGET"

# ── Config file ──────────────────────────────────────────────────────────────────
echo ""
echo "Installing config file…"
if [[ -f "$INSTALLED_CONFIG" ]]; then
    warn "Config already exists at $INSTALLED_CONFIG — leaving it untouched."
    warn "Edit it manually to change keybindings, or delete it to reset to defaults."
else
    cp "$CONFIG_FILE" "$INSTALLED_CONFIG"
    ok "Installed $INSTALLED_CONFIG"
fi

# ── Desktop entry (for keyboard shortcut / kglobalaccel) ─────────────────────
sed "s|\$HOME|$ACTUAL_HOME|g; s|%%EXEC%%|$BIN_TARGET|g" "$SCRIPT_DIR/src/dolphin-tab-switcher.desktop" \
    > "$DESKTOP_TARGET"
ok "Installed $DESKTOP_TARGET"

# ── KIO service menu (Dolphin right-click context menu) ───────────────────────
sed "s|\$HOME|$ACTUAL_HOME|g; s|%%EXEC%%|$BIN_TARGET|g" "$SCRIPT_DIR/src/servicemenus/dolphin-tab-switcher.desktop" \
    > "$SERVICEMENU_TARGET"
chmod +x "$SERVICEMENU_TARGET"
ok "Installed $SERVICEMENU_TARGET"

# ── Keyboard shortcut ─────────────────────────────────────────────────────────
echo ""
echo "Registering keyboard shortcut ($SHORTCUT)…"
# Use kwriteconfig6 to write the nested group entry
kwriteconfig6 \
    --file kglobalshortcutsrc \
    --group "services" \
    --group "dolphin-tab-switcher.desktop" \
    --key "_launch" \
    "$SHORTCUT"
ok "Shortcut registered in $KGLOBALSHORTCUTSRC"

# Restart kglobalacceld so the shortcut is live immediately
echo ""
echo "Restarting kglobalacceld…"
if pkill -f kglobalacceld 2>/dev/null; then
    sleep 0.8
fi
if /usr/lib/kglobalacceld &>/dev/null & then
    ok "kglobalacceld restarted"
else
    warn "kglobalacceld not found at /usr/lib/kglobalacceld — you may need to log out and back in for the shortcut to activate"
fi

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}Installation complete!${NC}"
echo ""
echo "  Press  $SHORTCUT  to open the tab switcher."
echo "  Right-click any folder in Dolphin to access 'Dolphin Tab Switcher' actions."
echo "  Run  dolphin-tab-switcher --dedup  to close duplicate tabs."
echo ""
echo "  To change the keyboard shortcut or in-popup keybindings:"
echo "    Edit  ~/.config/dolphin-tab-switcher.conf  (takes effect immediately)."
echo ""
echo "  To change the keyboard shortcut in KDE System Settings:"
echo "    System Settings → Shortcuts → Custom Shortcuts → Dolphin Tab Switcher"
