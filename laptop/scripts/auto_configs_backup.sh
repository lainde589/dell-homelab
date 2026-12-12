#!/bin/bash

DEST="$HOME/CONFIGS"
mkdir -p "$DEST/zorin_os" "$DEST/terminal" "$DEST/keepassxc" "$DEST/vscodium/User" "$DEST/rider" "$DEST/firefox_profile"



# 1. Zorin OS (full UI, panel, hotkeys)
dconf dump / > "$DEST/zorin_os/zorin_full_settings.ini" 2>/dev/null



# 2. Terminal
cp -f ~/.bashrc ~/.profile ~/.zshrc "$DEST/terminal/" 2>/dev/null



# 3. KeePassXC
cp -rf ~/.config/keepassxc/* "$DEST/keepassxc/" 2>/dev/null
cp -rf ~/.var/app/org.keepassxc.KeePassXC/config/keepassxc/* "$DEST/keepassxc/" 2>/dev/null



# 4. VSCodium
cp -f ~/.config/VSCodium/User/*.json "$DEST/vscodium/User/" 2>/dev/null
cp -rf ~/.config/VSCodium/User/snippets "$DEST/vscodium/User/" 2>/dev/null
cp -f ~/.var/app/com.vscodium.codium/config/VSCodium/User/*.json "$DEST/vscodium/User/" 2>/dev/null
codium --list-extensions > "$DEST/vscodium/extensions.txt" 2>/dev/null



# 5. JetBrains Rider (standard .config & Flatpak)
for RIDER_DIR in ~/.config/JetBrains/*Rider* ~/.var/app/com.jetbrains.Rider/config/JetBrains/*Rider*; do
    if [ -d "$RIDER_DIR" ]; then
        rsync -a --delete --exclude='ssl' --exclude='port*' "$RIDER_DIR" "$DEST/rider/" 2>/dev/null
    fi
done



# 6. Firefox (auto-detect the most recently active profile via places.sqlite)
FF_PLACES=$(find ~/.mozilla ~/.var/app/org.mozilla.firefox ~/snap/firefox -name "places.sqlite" -printf "%T@ %p\n" 2>/dev/null | sort -n | tail -n 1 | cut -d' ' -f2-)
if [ -n "$FF_PLACES" ]; then
    FF_PATH=$(dirname "$FF_PLACES")
    sqlite3 "$FF_PATH/places.sqlite" ".backup '$DEST/firefox_profile/places.sqlite'" 2>/dev/null || cp -f "$FF_PATH/places.sqlite" "$DEST/firefox_profile/" 2>/dev/null
    cp -f "$FF_PATH/prefs.js" "$FF_PATH/containers.json" "$FF_PATH/extension-preferences.json" "$DEST/firefox_profile/" 2>/dev/null
fi

date "+Last auto-backup completed: %Y-%m-%d %H:%M:%S" > "$DEST/LAST_BACKUP_STATUS.txt"



# 7. Package lists (for quick system recovery)
mkdir -p "$DEST/package_lists"

# Flatpak apps
flatpak list --app --columns=application > "$DEST/package_lists/flatpak_apps.txt" 2>/dev/null

# Snap packages
snap list | awk 'NR>1 {print $1}' > "$DEST/package_lists/snap_packages.txt" 2>/dev/null

# Manually installed APT packages
apt-mark showmanual > "$DEST/package_lists/apt_manual.txt" 2>/dev/null



# 8. LibreOffice (templates, macros, user configs)
mkdir -p "$DEST/libreoffice"

# Native version
cp -rf ~/.config/libreoffice/4/user/template/* "$DEST/libreoffice/" 2>/dev/null
cp -rf ~/.config/libreoffice/4/user/autocorr/* "$DEST/libreoffice/" 2>/dev/null

# Flatpak version
cp -rf ~/.var/app/org.libreoffice.LibreOffice/config/libreoffice/4/user/template/* "$DEST/libreoffice/" 2>/dev/null



# 9. Git and SSH
mkdir -p "$DEST/dev_environment"

# Global Git config (aliases, email, name)
cp -f ~/.gitconfig "$DEST/dev_environment/" 2>/dev/null

# SSH configs (hosts, ports) & public keys
mkdir -p "$DEST/dev_environment/ssh_public"
cp -f ~/.ssh/config "$DEST/dev_environment/ssh_public/" 2>/dev/null
cp -f ~/.ssh/*.pub "$DEST/dev_environment/ssh_public/" 2>/dev/null

