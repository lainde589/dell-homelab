# Dell Homelab & Self-Hosted Automation

Personal Linux home server infrastructure running on a repurposed Dell laptop. Handles automated Spotify library mirroring, cross-device file synchronization, power/battery monitoring, and SSH security alerts via Telegram.

## Architecture

```mermaid
graph TD
    subgraph Cloud / External
        SP[Spotify & YouTube]
        TG[Telegram Bot API]
    end

    subgraph ZeroTier Virtual LAN
        DELL[Dell Linux Server<br/>cron / spotdl / Syncthing]
        LOQ[Lenovo LOQ 15<br/>Zorin Linux / Win 11]
        S25[Samsung Galaxy S25+<br/>Android]
    end

    SP -->|Daily 04:00 sync| DELL
    DELL -->|Reports & Alerts| TG
    DELL <-->|Syncthing P2P| LOQ
    DELL <-->|Syncthing P2P| S25
    LOQ <-->|Syncthing P2P| S25
    LOQ -.->|SSH over ZeroTier| DELL
    S25 -.->|SSH over ZeroTier| DELL
```

## Core Stack
* **Server:** Dell laptop running Ubuntu/Debian Linux (headless)
* **Networking:** ZeroTier (private mesh VPN across all devices)
* **File Sync:** Syncthing (real-time P2P sync of music archive and configs)
* **Media Pipeline:** `spotdl` + `yt-dlp` + `ffmpeg`
* **Notifications:** Custom Telegram Bot wrapper (`tg-notify`)

## Scripts Overview

| Script | Schedule / Trigger | Description |
| :--- | :--- | :--- |
| `scripts/sync_spotify.sh` | Daily at `04:00` | Mirrors Spotify playlists to local MP3 (320k) + `.m3u8`, auto-deletes removed tracks, protects manual `[M] ` tracks, skips deletion on network errors, and filters resolved errors from Telegram reports. |
| `scripts/check_battery.sh` | Root `cron` | Monitors AC power status and battery level on the Dell server; sends Telegram alerts on power loss/restoration. |
| `scripts/ssh_login_alert.sh` | PAM / SSH login | Instant Telegram alert with hostname, user, IP, MAC, and active session count on every SSH connection. |
| `scripts/tg-notify` | Utility (`~/.local/bin`) | Lightweight wrapper for Telegram Bot API. Loads `BOT_TOKEN` and `CHAT_ID` from `~/.config/tg-notify.env`. |
| `laptop/scripts/auto_configs_backup.sh` | Daily at `18:00` & `@reboot` | Backs up Lenovo LOQ (Zorin Linux) OS configs, customizations, installed package lists to Syncthing `CONFIGS`. |
| `laptop/scripts/pdf` | On-demand CLI | Losslessly converts one or more images into a single PDF using `img2pdf`, suppressing invalid EXIF rotation warnings. |

## Quick Setup
1. Copy `configs/tg-notify.env.example` to `~/.config/tg-notify.env` and fill in your Telegram credentials.
2. Place `scripts/tg-notify` into `~/.local/bin/` and make it executable (`chmod +x`).
| `laptop/scripts/auto_configs_backup.sh` | Daily at `18:00` & `@reboot` | Backs up Lenovo LOQ (Zorin Linux) OS configs, customizations, installed package lists to Syncthing `CONFIGS`. |
| `laptop/scripts/pdf` | On-demand CLI | Losslessly converts one or more images into a single PDF using `img2pdf`, suppressing invalid EXIF rotation warnings. |
3. Place the remaining `.sh` scripts into `~/scripts/` and configure `crontab` based on `configs/crontab.example`.

For full OS, ZeroTier, SSH, UFW setup instructions, see [docs/SETUP.md](docs/SETUP.md).
