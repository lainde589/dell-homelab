#!/bin/bash

DEST="$HOME/CONFIGS"
mkdir -p "$DEST/ZorinOS" "$DEST/Terminal" "$DEST/KeePassXC" "$DEST/VSCodium/User" "$DEST/Rider" "$DEST/Firefox_Profile"

# 1. Zorin OS (full UI, panel, hotkeys)
dconf dump / > "$DEST/ZorinOS/zorin_full_settings.ini" 2>/dev/null

# 2. Terminal
cp -f ~/.bashrc ~/.profile ~/.zshrc "$DEST/Terminal/" 2>/dev/null

# 3. KeePassXC
cp -rf ~/.config/keepassxc/* "$DEST/KeePassXC/" 2>/dev/null
cp -rf ~/.var/app/org.keepassxc.KeePassXC/config/keepassxc/* "$DEST/KeePassXC/" 2>/dev/null

# 4. VSCodium
cp -f ~/.config/VSCodium/User/*.json "$DEST/VSCodium/User/" 2>/dev/null
cp -rf ~/.config/VSCodium/User/snippets "$DEST/VSCodium/User/" 2>/dev/null
cp -f ~/.var/app/com.vscodium.codium/config/VSCodium/User/*.json "$DEST/VSCodium/User/" 2>/dev/null
codium --list-extensions > "$DEST/VSCodium/extensions.txt" 2>/dev/null

# 5. JetBrains Rider (standard .config & Flatpak)
for RIDER_DIR in ~/.config/JetBrains/*Rider* ~/.var/app/com.jetbrains.Rider/config/JetBrains/*Rider*; do
    if [ -d "$RIDER_DIR" ]; then
        rsync -a --delete --exclude='ssl' --exclude='port*' "$RIDER_DIR" "$DEST/Rider/" 2>/dev/null
    fi
done

# 6. Firefox (auto-detect the most recently active profile via places.sqlite)
FF_PLACES=$(find ~/.mozilla ~/.var/app/org.mozilla.firefox ~/snap/firefox -name "places.sqlite" -printf "%T@ %p\n" 2>/dev/null | sort -n | tail -n 1 | cut -d' ' -f2-)
if [ -n "$FF_PLACES" ]; then
    FF_PATH=$(dirname "$FF_PLACES")
    sqlite3 "$FF_PATH/places.sqlite" ".backup '$DEST/Firefox_Profile/places.sqlite'" 2>/dev/null || cp -f "$FF_PATH/places.sqlite" "$DEST/Firefox_Profile/" 2>/dev/null
    cp -f "$FF_PATH/prefs.js" "$FF_PATH/containers.json" "$FF_PATH/extension-preferences.json" "$DEST/Firefox_Profile/" 2>/dev/null
fi

date "+Last auto-backup completed: %Y-%m-%d %H:%M:%S" > "$DEST/LAST_BACKUP_STATUS.txt"

# 7. Package lists (for quick system recovery)
mkdir -p "$DEST/Package_Lists"

# Flatpak apps
flatpak list --app --columns=application > "$DEST/Package_Lists/flatpak_apps.txt" 2>/dev/null

# Snap packages
snap list | awk 'NR>1 {print $1}' > "$DEST/Package_Lists/snap_packages.txt" 2>/dev/null

# Manually installed APT packages
apt-mark showmanual > "$DEST/Package_Lists/apt_manual.txt" 2>/dev/null

# 8. LibreOffice (templates, macros, user configs)
mkdir -p "$DEST/LibreOffice"

# Native version
cp -rf ~/.config/libreoffice/4/user/template/* "$DEST/LibreOffice/" 2>/dev/null
cp -rf ~/.config/libreoffice/4/user/autocorr/* "$DEST/LibreOffice/" 2>/dev/null

# Flatpak version
cp -rf ~/.var/app/org.libreoffice.LibreOffice/config/libreoffice/4/user/template/* "$DEST/LibreOffice/" 2>/dev/null

# 9. Git and SSH
mkdir -p "$DEST/Dev_Environment"

# Global Git config (aliases, email, name)
cp -f ~/.gitconfig "$DEST/Dev_Environment/" 2>/dev/null

# SSH configs (hosts, ports) & public keys
mkdir -p "$DEST/Dev_Environment/SSH_Public"
cp -f ~/.ssh/config "$DEST/Dev_Environment/SSH_Public/" 2>/dev/null
cp -f ~/.ssh/*.pub "$DEST/Dev_Environment/SSH_Public/" 2>/dev/null
