## Backup files

- ~/.config/sops/age/keys.txt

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

Tailscale

```bash
curl -fsSL https://tailscale.com/install.sh | sh

# mtu workaround
sudo ip link set tailscale0 mtu 1200
```

DSH を Tailscale Serve で配信する場合、tailscaled の状態も作り直される。operator と Serve の設定は [WSL.md](WSL.md) の「DSH Web GUI を Tailscale Serve で見る」に従って入れ直す。

Timezone

```bash
sudo timedatectl set-timezone Asia/Tokyo
```
