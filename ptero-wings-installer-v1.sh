#!/bin/bash
# 🟦 Optimo Plays Pterodactyl Wings Auto Installer
# Inspired by pterodactyl-installer.se
# Made with ❤️ by Optimo Plays

set -e
echo -e "\n🟦 Optimo Plays Pterodactyl Wings Installer\n"

# --- Ask for basic info ---
read -p "🌐 Enter your panel domain (e.g. panel.example.com): " PANEL_DOMAIN
read -p "🖥️  Enter node name (e.g. node1): " NODE_NAME

# --- Update system & install dependencies ---
apt update -y && apt upgrade -y
apt install -y curl wget sudo unzip git apt-transport-https ca-certificates gnupg lsb-release

# --- Install Docker ---
echo -e "\n🐳 Installing Docker..."
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
apt update -y && apt install -y docker-ce docker-ce-cli containerd.io

systemctl enable --now docker

# --- Install Node.js for dependencies ---
curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
apt install -y nodejs

# --- Install Wings ---
echo -e "\n🕊️  Installing Pterodactyl Wings..."
mkdir -p /etc/pterodactyl
cd /etc/pterodactyl
curl -Lo wings https://github.com/pterodactyl/wings/releases/latest/download/wings_linux_amd64
chmod +x wings

# --- Create systemd service ---
cat >/etc/systemd/system/wings.service <<EOF
[Unit]
Description=Pterodactyl Wings Daemon
After=docker.service
Requires=docker.service
PartOf=docker.service

[Service]
User=root
WorkingDirectory=/etc/pterodactyl
LimitNOFILE=4096
PIDFile=/var/run/wings.pid
ExecStart=/etc/pterodactyl/wings
Restart=on-failure
StartLimitInterval=180
StartLimitBurst=30
TimeoutStopSec=10

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable wings
systemctl start wings

# --- Summary ---
echo -e "\n✅ Wings Installed Successfully!"
echo "🕊️  Node Name: ${NODE_NAME}"
echo "🌐 Panel: https://${PANEL_DOMAIN}"
echo "📁 Config location: /etc/pterodactyl/config.yml"
echo "⚙️  To configure your node, go to your panel -> Nodes -> ${NODE_NAME} -> Configuration"
echo "💬 Installed with ❤️ by Optimo Plays"