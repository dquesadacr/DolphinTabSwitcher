#!/usr/bin/env bash
# uninstall.sh — Remove all files installed by DolphinTabSwitcher
#
# Can be run standalone (without the project directory) because it reads
# the install location from the installed config file.
#
# Usage:
#   bash uninstall.sh           interactive (prompts for optional items)
#   bash uninstall.sh --yes     remove everything without prompting

set -euo pipefail

ACTUAL_HOME="$(eval echo ~)"
INSTALLED_CONFIG="$ACTUAL_HOME/.config/dolphin-tab-switcher.conf"
KGLOBALSHORTCUTSRC="$ACTUAL_HOME/.config/kglobalshortcutsrc"
ROFI_THEME="$ACTUAL_HOME/.local/share/rofi/themes/kde-dolphin.rasi"
DESKTOP_TARGET="$ACTUAL_HOME/.local/share/applications/dolphin-tab-switcher.desktop"
SERVICEMENU_TARGET="$ACTUAL_HOME/.local/share/kio/servicemenus/dolphin-tab-switcher.desktop"
DATA_DIR="$ACTUAL_HOME/.local/share/dolphin-tab-switcher"

YES_ALL=false
if [[ "${1:-}" == "--yes" ]]; then
    YES_ALL=true
fi

# ── Colours ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
ok()   { echo -e "${GREEN}  ✓${NC}  $*"; }
warn() { echo -e "${YELLOW}  !${NC}  $*"; }
err()  { echo -e "${RED}  ✗${NC}  $*"; }

ask() {
    # ask "prompt" → returns 0 (yes) or 1 (no)
    if $YES_ALL; then return 0; fi
    read -r -p "    $1 [y/N] " yn
    [[ "${yn:-N}" =~ ^[Yy]$ ]]
}

# ── Read INSTALL_DIR from installed config ────────────────────────────────────
INSTALL_DIR="$ACTUAL_HOME/.local/bin"   # default fallback
if [[ -f "$INSTALLED_CONFIG" ]]; then
    val=$(grep "^INSTALL_DIR=" "$INSTALLED_CONFIG" 2>/dev/null | head -1 | cut -d= -f2-)
    if [[ -n "$val" ]]; then
        INSTALL_DIR="${val/#\~/$ACTUAL_HOME}"
    fi
fi
BIN_TARGET="$INSTALL_DIR/dolphin-tab-switcher"

# ── Header ────────────────────────────────────────────────────────────────────
echo ""
echo "Uninstalling DolphinTabSwitcher…"
echo "  Script:      $BIN_TARGET"
echo "  Config:      $INSTALLED_CONFIG"
echo "  Data:        $DATA_DIR"
echo ""

# ── Remove core files (always) ────────────────────────────────────────────────
for f in "$BIN_TARGET" "$DESKTOP_TARGET" "$SERVICEMENU_TARGET" "$ROFI_THEME"; do
    if [[ -f "$f" ]]; then
        rm -f "$f" && ok "Removed $f"
    else
        warn "Not found:  $f"
    fi
done

# ── Remove global shortcut entry from kglobalshortcutsrc ─────────────────────
if grep -q "dolphin-tab-switcher.desktop" "$KGLOBALSHORTCUTSRC" 2>/dev/null; then
    python3 - "$KGLOBALSHORTCUTSRC" << 'PYEOF'
import sys, re
path = sys.argv[1]
text = open(path).read()
text = re.sub(
    r'\[services\]\[dolphin-tab-switcher\.desktop\][^\[]*',
    '', text, flags=re.DOTALL
)
open(path, 'w').write(text)
PYEOF
    ok "Removed shortcut from $KGLOBALSHORTCUTSRC"
fi

# ── Config file (optional) ────────────────────────────────────────────────────
echo ""
if [[ -f "$INSTALLED_CONFIG" ]]; then
    if ask "Remove config file $INSTALLED_CONFIG?"; then
        rm -f "$INSTALLED_CONFIG" && ok "Removed $INSTALLED_CONFIG"
    else
        ok "Kept $INSTALLED_CONFIG"
    fi
fi

# ── Data directory: history + pinned tabs (optional) ─────────────────────────
if [[ -d "$DATA_DIR" ]]; then
    file_list=$(find "$DATA_DIR" -maxdepth 1 -type f 2>/dev/null | sort)
    if [[ -n "$file_list" ]]; then
        echo ""
        echo "  Data files found:"
        while IFS= read -r f; do
            lines=$(wc -l < "$f" 2>/dev/null || echo 0)
            echo "    $f  ($lines lines)"
        done <<< "$file_list"
        echo ""
        if ask "Remove data directory $DATA_DIR (history + pins)?"; then
            rm -rf "$DATA_DIR" && ok "Removed $DATA_DIR"
        else
            ok "Kept $DATA_DIR"
        fi
    else
        rmdir "$DATA_DIR" 2>/dev/null && ok "Removed empty $DATA_DIR" || true
    fi
fi

# ── Restart kglobalacceld ─────────────────────────────────────────────────────
echo ""
if pkill -f kglobalacceld 2>/dev/null; then
    sleep 0.5
    /usr/lib/kglobalacceld &>/dev/null & disown
    ok "kglobalacceld restarted (shortcut removed from KDE)"
fi

echo ""
echo -e "${GREEN}Uninstall complete.${NC}"
echo ""
