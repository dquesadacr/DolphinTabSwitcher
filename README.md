# DolphinTabSwitcher

A rofi-based tab switcher for the **KDE Dolphin** file manager.  
Press a keyboard shortcut to get an instant, searchable popup of all your open Dolphin tabs, styled to match your current KDE color scheme.

---

## Features

- **Switch tabs** — searchable rofi popup, fully keyboard-driven
- **Close tabs** — press `Delete` on any entry; closed tab is saved to history
- **Open new tab from popup** — type any path and press `Enter` (or `Alt+Return` to force-open exactly what you typed, even if a list item is highlighted)
- **KDE-themed UI** — reads `~/.config/kdeglobals` on every launch; follows day/night color scheme changes automatically
- **Duplicate tab tags** — duplicate URLs are labelled `[DUP]` inline so you can see them at a glance
- **Deduplicate tabs** — `Ctrl+D` in popup, or `dolphin-tab-switcher --dedup` from the command line; pinned tabs are never removed
- **Recently-closed history** — `Ctrl+R` opens a second picker of the last 20 closed tabs; `Enter` reopens selected URL in a new tab
- **Pinned tabs** — `Alt+P` toggles a pin (📌) on any tab; pinned tabs are immune to all dedup operations and protected from accidental deletion
- **Multi-window** — if multiple Dolphin windows are open, a window-picker appears first
- **Right-click integration** — KIO service menu adds *Open Tab Switcher* and *Close Duplicate Tabs* to Dolphin's folder context menu
- **Fully configurable** — all keybindings and the install path are set in a plain-text config file

---

## Requirements

| Dependency | Min version | Notes |
|-----------|------------|-------|
| KDE Plasma | 6.x | Tested: Plasma 6.6.4 |
| Dolphin | 25.x | Must have session auto-save enabled (default) |
| Python | 3.10+ | Uses walrus operator (`:=`) and union types (`str \| None`) |
| rofi | 1.7+ | Window switcher / dmenu replacement |
| qdbus6 | any | Part of `qt6-tools` or `plasma-workspace` |
| dbus-send | any | Usually pre-installed |
| notify-send | any | Part of `libnotify` |

---

## Installation

### Automatic (recommended)

```bash
git clone https://github.com/dquesadacr/DolphinTabSwitcher.git
cd DolphinTabSwitcher

# Optional: edit config.conf to change the shortcut, install path, or keybindings
# before running the installer.

bash install.sh
```

The installer:
1. Checks all dependencies and aborts with helpful messages if any are missing
2. Reads `config.conf` for `SHORTCUT` and `INSTALL_DIR`
3. Installs the script to `INSTALL_DIR` (default `~/.local/bin/`)
4. Installs `config.conf` → `~/.config/dolphin-tab-switcher.conf` (skipped if file already exists, to protect your edits)
5. Installs the KIO service menu to `~/.local/share/kio/servicemenus/`
6. Installs the desktop entry to `~/.local/share/applications/`
7. Registers the global keyboard shortcut via `kwriteconfig6`
8. Restarts `kglobalacceld` so the shortcut is active immediately

To uninstall:
```bash
# Interactive (prompts before removing config + history)
bash uninstall.sh

# Non-interactive (remove everything, no prompts)
bash uninstall.sh --yes

# Or via the installer:
bash install.sh --uninstall [--yes]
```

`uninstall.sh` is standalone — it reads `INSTALL_DIR` from the installed config file (`~/.config/dolphin-tab-switcher.conf`) so it works from any directory, not just the project folder.

### Manual

<details>
<summary>Click to expand manual steps</summary>

**1. Copy the main script**
```bash
cp src/dolphin-tab-switcher ~/.local/bin/
chmod +x ~/.local/bin/dolphin-tab-switcher
```

**2. Install the config file** (only needed once; skip if you already have one)
```bash
cp config.conf ~/.config/dolphin-tab-switcher.conf
```

**3. Install the desktop entry** (for keyboard shortcut registration with kglobalaccel)
```bash
mkdir -p ~/.local/share/applications
sed "s|\$HOME|$HOME|g" src/dolphin-tab-switcher.desktop \
    > ~/.local/share/applications/dolphin-tab-switcher.desktop
```

**4. Install the KIO service menu** (Dolphin right-click context menu)
```bash
mkdir -p ~/.local/share/kio/servicemenus
sed "s|\$HOME|$HOME|g" src/servicemenus/dolphin-tab-switcher.desktop \
    > ~/.local/share/kio/servicemenus/dolphin-tab-switcher.desktop
chmod +x ~/.local/share/kio/servicemenus/dolphin-tab-switcher.desktop
```

**5. Register the keyboard shortcut**
```bash
kwriteconfig6 \
    --file kglobalshortcutsrc \
    --group "services" \
    --group "dolphin-tab-switcher.desktop" \
    --key "_launch" \
    "Meta+Alt+T"
pkill kglobalacceld; sleep 0.8; /usr/lib/kglobalacceld &
```

</details>

---

## Configuration

Edit `~/.config/dolphin-tab-switcher.conf` — changes take effect immediately on the next popup, no restart needed.

```ini
# Global KDE shortcut (KDE notation: Meta, Alt, Ctrl, Shift + key)
SHORTCUT=Meta+Alt+T

# Install directory (must be on $PATH; ~ is expanded)
INSTALL_DIR=~/.local/bin

# In-popup keybindings (rofi key notation, see rofi(1) → KEYS)
KEY_CLOSE=Delete        # close the selected tab
KEY_DEDUP=ctrl+d        # deduplicate all tabs
KEY_HISTORY=ctrl+r      # browse recently-closed tabs
KEY_PIN=alt+p           # toggle pin on selected tab
KEY_OPEN=alt+Return     # force-open exactly what was typed (ignore highlighted item)
```

### Pinned tabs

Pins are stored as plain text in `~/.local/share/dolphin-tab-switcher/pinned.txt`, one URL per line. You can edit this file directly. Pinned tabs:

- Display a 📌 icon in the popup
- Are **never removed** by dedup (`Ctrl+D` or `--dedup`)
- Trigger a warning notification if you try to `Delete` them ("unpin first")

### Recently-closed history

Up to 20 recently closed URLs are stored in `~/.local/share/dolphin-tab-switcher/history.txt`. The `MAX_HISTORY` constant at the top of the script controls the limit.

---

## Usage

| Action | How |
|--------|-----|
| Open tab switcher | `Meta + Alt + T` (configurable) |
| Switch to tab | Highlight entry + `Enter` |
| Close a tab | Highlight entry + `Delete` |
| Open typed path as new tab | Type path + `Enter` (when no existing tab matches exactly) |
| Force-open typed path | Type path + `Alt+Return` (ignores any highlighted item) |
| Deduplicate tabs | `Ctrl+D` in popup, or `dolphin-tab-switcher --dedup` |
| Browse recently closed tabs | `Ctrl+R` in popup |
| Toggle pin on a tab | `Alt+P` in popup |
| Cancel | `Esc` |
| Service menu | Right-click any folder in Dolphin |

In the popup:
- `▶` marks the currently active tab
- 📌 marks pinned tabs
- `[DUP]` marks tabs with a duplicate URL in the same window
- `[split]` marks tabs open in split-view mode

---

## How it works

### Session file parsing

Dolphin auto-saves its window state every ~22 seconds to:
```
~/.config/session/dolphin_dolphin_dolphin
```

This is a KConfig text file. Each tab's URL and split-view state are stored as a **binary-encoded blob** using KConfig's escape format (`\xNN` for non-printable bytes).

The script decodes each blob using a custom `kconfig_decode()` + `read_qurl()` parser that understands the underlying QDataStream binary layout:

```
[4 bytes big-endian]  version (2 or 3)
[1 byte]              is_split flag
[4 bytes big-endian]  URL byte length
[N bytes UTF-8]       URL string
```

### Tab switching via D-Bus

Dolphin exposes a D-Bus interface while running:

| Item | Value |
|------|-------|
| Service | `org.kde.dolphin-{PID}` (discovered via `qdbus6`) |
| Object path | `/dolphin/Dolphin_1` |
| Method | `org.kde.dolphin.MainWindow.openDirectories(urls, new_tab)` |

- `new_tab=false` activates an existing tab at that URL instead of opening a new one
- `new_tab=true` opens a new tab (used for history reopening and the open-typed-path feature)

### Tab closing

Dolphin's D-Bus API has no `closeTab(N)` method. The workaround:

1. `openDirectories(url, false)` — makes the target tab active
2. Trigger the `file_close` KDE action:
   ```
   qdbus6 org.kde.dolphin-{PID} /dolphin/Dolphin_1/actions/file_close trigger
   ```

The closed tab is removed from the in-memory list immediately so the popup is responsive; the session file catches up after its ~22s autosave cycle.

### Rofi theming

On every run the script reads `~/.config/kdeglobals` and generates a `.rasi` theme at `~/.local/share/rofi/themes/kde-dolphin.rasi` using:

| kdeglobals key | Used for |
|---------------|----------|
| `Colors:Window/BackgroundNormal` | Window + list background |
| `Colors:Window/BackgroundAlternate` | Header / message bar background |
| `Colors:Window/ForegroundNormal` | Primary text |
| `Colors:Window/ForegroundInactive` | Hint / secondary text |
| `Colors:Selection/BackgroundNormal` | Selected item highlight |
| `Colors:Selection/ForegroundNormal` | Selected item text |
| `Colors:Window/DecorationFocus` | Accent border |
| `General/font` | Font family + size |

---

## Files installed

| Path | Purpose |
|------|---------|
| `~/.local/bin/dolphin-tab-switcher` | Main Python script |
| `~/.config/dolphin-tab-switcher.conf` | Runtime configuration (keybindings, install path) |
| `~/.local/share/dolphin-tab-switcher/pinned.txt` | Pinned tab URLs (one per line) |
| `~/.local/share/dolphin-tab-switcher/history.txt` | Recently-closed tab URLs (one per line) |
| `~/.local/share/applications/dolphin-tab-switcher.desktop` | Desktop entry for kglobalaccel shortcut registration |
| `~/.local/share/kio/servicemenus/dolphin-tab-switcher.desktop` | KIO service menu (Dolphin right-click context menu) |
| `~/.config/kglobalshortcutsrc` | Modified to add the global shortcut entry |
| `~/.local/share/rofi/themes/kde-dolphin.rasi` | Auto-generated rofi theme (recreated on each run) |

---

## Project structure

```
DolphinTabSwitcher/
├── README.md
├── config.conf                             # Template config (edit ~/.config/dolphin-tab-switcher.conf for live changes)
├── install.sh                              # Automated installer (delegates --uninstall to uninstall.sh)
├── uninstall.sh                            # Standalone uninstaller (reads install path from installed config)
└── src/
    ├── dolphin-tab-switcher                # Main Python script
    ├── dolphin-tab-switcher.desktop        # Desktop entry (kglobalaccel)
    └── servicemenus/
        └── dolphin-tab-switcher.desktop    # KIO service menu
```

> **Config note:** `config.conf` in the project root is a *template* used by `install.sh` on first install. The script reads `~/.config/dolphin-tab-switcher.conf` at runtime — edit that file directly for immediate effect (no reinstall needed).

> **Rofi key notation:** Only `Ctrl+key`, `Alt+key`, and special keys (Delete, Return, F1–F12) work as custom bindings. `Shift+letter` is not usable — rofi dmenu treats it as typed input.

---

## License

MIT — do whatever you want with it.

