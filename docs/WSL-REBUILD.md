## Install Ubuntu

```powershell
wsl.exe --list --online
wsl.exe --install --distribution Ubuntu-26.04 # Use latest version
```

## `/etc/wsl.conf`

```bash
sudo tee /etc/wsl.conf >/dev/null <<'EOF'
[boot]
systemd=true

[interop]
appendWindowsPath=false

[user]
default=sotiak

[network]
hostname=e14-wsl
EOF
```

## Install system packages

```bash
sudo apt update
sudo apt install -y zsh openssh-server curl
chsh -s /usr/bin/zsh
```

## Install Tailscale for remote control

```bash
curl -fsSL https://tailscale.com/install.sh | sh

# mtu workaround
sudo ip link set tailscale0 mtu 1200
```

(set Timezone to Asia/Tokyo)

```bash
sudo timedatectl set-timezone Asia/Tokyo
```
