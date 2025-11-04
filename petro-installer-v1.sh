#!/bin/bash
# 🟦 Optimo Plays Pterodactyl Auto Installer
# Inspired by pterodactyl-installer.se
# Made with ❤️ by Optimo Plays

set -e
echo -e "\n🟦 Optimo Plays Pterodactyl Installer\n"

# --- Ask for basic info ---
read -p "🌐 Enter your domain (FQDN): " FQDN
read -p "📧 Enter admin email: " ADMIN_EMAIL
read -p "👤 Enter admin username: " ADMIN_USER
read -p "🧍 Enter admin first name: " ADMIN_FIRST
read -p "🧍 Enter admin last name: " ADMIN_LAST
read -sp "🔒 Enter admin password: " ADMIN_PASS; echo

# --- Update system & install dependencies ---
apt update -y && apt upgrade -y
apt install -y curl wget sudo unzip git nginx software-properties-common lsb-release ca-certificates apt-transport-https

LC_ALL=C.UTF-8 add-apt-repository -y ppa:ondrej/php
apt update -y && apt install -y php8.2 php8.2-{cli,gd,mysql,mbstring,bcmath,xml,curl,zip,intl,fpm,common} composer nodejs npm redis-server

# --- Download and install Pterodactyl Panel ---
mkdir -p /var/www/pterodactyl && cd /var/www/pterodactyl
curl -Lo panel.tar.gz https://github.com/pterodactyl/panel/releases/latest/download/panel.tar.gz
tar -xzvf panel.tar.gz && rm panel.tar.gz
cp .env.example .env
composer install --no-dev --optimize-autoloader

# --- Configure basic .env values (without DB setup) ---
sed -i "s|APP_URL=.*|APP_URL=https://${FQDN}|g" .env

php artisan key:generate --force
php artisan migrate --seed --force

# --- Create admin user ---
php artisan p:user:make \
  --email="${ADMIN_EMAIL}" \
  --username="${ADMIN_USER}" \
  --password="${ADMIN_PASS}" \
  --name-first="${ADMIN_FIRST}" \
  --name-last="${ADMIN_LAST}" \
  --admin=1

# --- Build frontend & optimize ---
npm install --legacy-peer-deps && npm run build
php artisan optimize:clear

# --- Nginx basic config ---
cat >/etc/nginx/sites-enabled/pterodactyl.conf <<EOF
server {
    listen 80;
    server_name ${FQDN};
    root /var/www/pterodactyl/public;
    index index.php;
    client_max_body_size 100m;
    location / { try_files \$uri \$uri/ /index.php?\$query_string; }
    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.2-fpm.sock;
    }
}
EOF

systemctl restart nginx

# --- Summary ---
echo -e "\n✅ Pterodactyl Installed Successfully!"
echo "🌐 URL: https://${FQDN}"
echo "📧 Email: ${ADMIN_EMAIL}"
echo "👤 Username: ${ADMIN_USER}"
echo "🧍 Name: ${ADMIN_FIRST} ${ADMIN_LAST}"
echo "🔑 Password: ${ADMIN_PASS}"
echo "💬 Installed with ❤️ by Optimo Plays"