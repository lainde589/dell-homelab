#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
SFX_BIN="$SCRIPT_DIR/sfx.sh"

echo "[*] Linking /usr/local/bin/sfx -> $SFX_BIN"
chmod +x "$SFX_BIN"
sudo ln -sf "$SFX_BIN" /usr/local/bin/sfx

echo "[*] Creating systemd services..."
sudo tee /etc/systemd/system/sfx-boot.service > /dev/null << 'UNIT'
[Unit]
Description=SFX Startup Sound
After=sound.target multi-user.target
Wants=sound.target

[Service]
Type=oneshot
ExecStartPre=/bin/sleep 2
ExecStart=/usr/local/bin/sfx play startup

[Install]
WantedBy=multi-user.target
UNIT

sudo tee /etc/systemd/system/sfx-shutdown.service > /dev/null << 'UNIT'
[Unit]
Description=SFX Shutdown/Reboot Sound
DefaultDependencies=no
Before=poweroff.target halt.target reboot.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/sfx play reboot

[Install]
WantedBy=poweroff.target halt.target reboot.target
UNIT

sudo tee /etc/systemd/system/sfx-daemon.service > /dev/null << 'UNIT'
[Unit]
Description=SFX Hardware & Network Event Daemon
After=network.target sound.target

[Service]
Type=simple
ExecStart=/usr/local/bin/sfx daemon
Restart=always

[Install]
WantedBy=multi-user.target
UNIT

echo "[*] Removing legacy USB udev rule if present..."
sudo rm -f /etc/udev/rules.d/99-sfx-usb.rules
sudo udevadm control --reload-rules

echo "[*] Configuring PAM hook for SSH login/logout..."
PAM_LINE="session optional pam_exec.so /usr/local/bin/sfx ssh"
if ! grep -qF "$PAM_LINE" /etc/pam.d/sshd; then
    echo "$PAM_LINE" | sudo tee -a /etc/pam.d/sshd > /dev/null
fi

echo "[*] Reloading daemons and enabling services..."
sudo systemctl daemon-reload
sudo systemctl enable sfx-boot.service sfx-shutdown.service
sudo systemctl enable --now sfx-daemon.service

echo "[+] Done! Audio telemetry installed."
