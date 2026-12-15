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
| `server/scripts/sfx.sh` | `systemd` daemon & PAM | Plays `.ogg` sound cues via ALSA (`ogg123`) on boot/reboot, SSH login/logout, USB/AC plug events, battery thresholds, link drops, and Spotify sync completion. |
| `server/scripts/install_sfx.sh` | One-time setup | Symlinks `sfx` to `/usr/local/bin/`, creates `systemd` units (`boot`, `shutdown`, `daemon`), and configures the PAM SSH hook. |

### Specs
- **Model:** Dell Inspiron 15 3520 (repurposed mainboard in DIY acrylic frame)
- **CPU:** Intel Core i3-1215U (12th Gen, 6 cores / 8 threads, up to 4.40 GHz)
- **RAM:** 16 GB DDR4 (14.81 GiB usable)
- **Storage:** 512 GB Solidigm P41 Plus NVMe SSD
- **Battery / UPS:** Original 41Wh Dell battery (handles power outages natively)
- **OS:** Ubuntu 26.10 (headless)

<details>
<summary>System Overview (btop)</summary>

<p align="center">
  <img src="assets/btop.png" width="700">
</p>

</details>

## Hardware & Build

<p align="center">
  <img src="assets/frame-vertical.png" width="400">
  <img src="assets/frame-top.png" width="400">
</p>

This used to be my daily Dell laptop until I spilled sweet tea on it a couple of times and some of the keys completely stopped working. Over the summer, while visiting family back home in Bishkek, I bought a new Lenovo laptop and was left figuring out what to do with the old one. Nobody really wants a laptop with dead keys (even with an external keyboard), and paying for a repair didn't make much sense.

I opened it up to see what I could do with the parts. First, I detached the display panel and ordered a controller board from AliExpress to turn it into a standalone external monitor. I actually had to order it twice because the first one was 30-pin instead of 40-pin. It worked fine for a couple of weeks until the controller board died, so I just set the screen aside in a corner.

For the rest of the laptop, I went to a hardware store, picked up some U-channel profiles and clear acrylic sheets, and put this custom open-view frame together. It originally ran Zorin OS, then I wiped it and switched to headless Ubuntu Server. The speakers also came off early on due to weak factory soldering, so I recently ordered a smart soldering iron, soldered them back on, and wrote a small sound daemon (`sfx.sh`) for basic audio feedback (boot, SSH logins, USB/power events, etc.).

## Quick Setup
1. Copy `configs/tg-notify.env.example` to `~/.config/tg-notify.env` and fill in your Telegram credentials.
2. Place `scripts/tg-notify` into `~/.local/bin/` and make it executable (`chmod +x`).
| `laptop/scripts/auto_configs_backup.sh` | Daily at `18:00` & `@reboot` | Backs up Lenovo LOQ (Zorin Linux) OS configs, customizations, installed package lists to Syncthing `CONFIGS`. |
| `laptop/scripts/pdf` | On-demand CLI | Losslessly converts one or more images into a single PDF using `img2pdf`, suppressing invalid EXIF rotation warnings. |
3. Place the remaining `.sh` scripts into `~/scripts/` and configure `crontab` based on `configs/crontab.example`.

For full OS, ZeroTier, SSH, UFW setup instructions, see [docs/SETUP.md](docs/SETUP.md).
