# Server & Network Setup Guide

Step-by-step instructions and troubleshooting notes for deploying the Dell homelab server and connecting client devices via ZeroTier and Syncthing.

## 1. ZeroTier Mesh VPN

### Standard Installation
```bash
curl -s [https://install.zerotier.com](https://install.zerotier.com) | sudo bash
sudo zerotier-cli join <NETWORK_ID>
```

### Fix "Unknown OS" Error on Zorin OS
ZeroTier's install script may not recognize Zorin OS directly:
1. Open `/etc/os-release` (`sudo nano /etc/os-release`).
2. Temporarily change `ID=zorin` to `ID=ubuntu`.
3. Run the ZeroTier installation script again.
4. Immediately revert `ID=ubuntu` back to `ID=zorin`.

### Fix "status=127" (Missing OpenSSL) on Dell
```bash
sudo apt install libssl3
sudo apt --fix-broken install
sudo apt install --reinstall zerotier-one
```

### Reset Blocked Systemd Service (`Start-Limit-Hit`)
```bash
sudo systemctl reset-failed zerotier-one.service
sudo systemctl start zerotier-one.service
sudo systemctl status zerotier-one.service
```

## 2. Server Hardware & Daemons

### Prevent Dell Server from Sleeping When Lid is Closed
1. Edit `/etc/systemd/logind.conf`:
   ```bash
   sudo nano /etc/systemd/logind.conf
   ```
2. Uncomment/set the following line:
   ```ini
   HandleLidSwitch=ignore
   ```
3. Apply changes:
   ```bash
   sudo systemctl restart systemd-logind
   ```

### Enable SSH Server on Desktop Linux (Lenovo)
Desktop distributions usually include only the SSH client by default:
```bash
sudo apt install openssh-server
sudo systemctl enable --now ssh
```

## 3. Firewall (UFW) Basics

```bash
# Enable and check status
sudo ufw enable
sudo ufw status verbose

# Open required ports (SSH, Syncthing sync, Syncthing Web GUI)
sudo ufw allow ssh
sudo ufw allow 22000/tcp
sudo ufw allow <SYNCTHING_GUI_PORT>/tcp
```

## 4. Diagnostics & Monitoring

```bash
# Interactive CPU, RAM, and process monitor
btop

# Check shared library dependencies for a broken binary
ldd /usr/sbin/zerotier-one
```
