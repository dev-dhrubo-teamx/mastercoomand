#!/usr/bin/env bash
set -e

echo "======================================"
echo " Smart Master Installer"
echo " Termux / Ubuntu auto-detect"
echo "======================================"

# -------- ENV DETECTION --------
if command -v pkg >/dev/null 2>&1; then
  ENV="TERMUX"
elif command -v apt >/dev/null 2>&1; then
  ENV="UBUNTU"
else
  echo "❌ Unsupported environment"
  exit 1
fi

echo "[*] Detected environment: $ENV"

# -------- TERMUX MODE --------
if [ "$ENV" = "TERMUX" ]; then
  echo "[+] Running Termux setup..."

  pkg update -y
  pkg install -y proot-distro curl wget

  if ! proot-distro list | grep -q ubuntu; then
    echo "[+] Installing Ubuntu proot..."
    proot-distro install ubuntu
  fi

  echo "[+] Entering Ubuntu proot..."
  exec proot-distro login ubuntu -- bash /root/.master-install.sh
fi

# -------- UBUNTU MODE --------
if [ "$ENV" = "UBUNTU" ]; then
  echo "[+] Running Ubuntu setup..."

  # Avoid re-run loop
  if [ ! -f /root/.master-install.sh ]; then
    cp "$0" /root/.master-install.sh
    chmod +x /root/.master-install.sh
  fi

  # Clean broken repos
  rm -f /etc/apt/sources.list.d/ajenti.list 2>/dev/null || true
  rm -f /etc/apt/sources.list.d/webmin.list 2>/dev/null || true
  sed -i '/ajenti/d;/webmin/d' /etc/apt/sources.list || true

  apt update
  apt upgrade -y

  apt install -y \
    curl wget gnupg2 ca-certificates \
    sudo perl mariadb-client

  # Webmin repo
  curl -fsSL https://download.webmin.com/jcameron-key.asc \
    | gpg --dearmor -o /usr/share/keyrings/webmin.gpg

  echo "deb [signed-by=/usr/share/keyrings/webmin.gpg] \
https://download.webmin.com/download/repository sarge contrib" \
    > /etc/apt/sources.list.d/webmin.list

  apt update
  apt install -y webmin mariadb-server

  # MySQL root password setup
  mysql -u root <<MYSQL
ALTER USER 'root'@'localhost'
IDENTIFIED VIA mysql_native_password
USING PASSWORD('root');
FLUSH PRIVILEGES;
MYSQL

  IP=$(hostname -I | awk '{print $1}')

  echo "======================================"
  echo " ✅ INSTALL COMPLETE"
  echo
  echo " 🌐 Webmin:"
  echo "   https://$IP:10000"
  echo
  echo " 🗄️ MySQL:"
  echo "   user: root"
  echo "   pass: root"
  echo
  echo " 🔑 mysql:"
  echo "   mysql -u root -p"
  echo " 🔑 mysqladmin:"
  echo "   mysqladmin -u root -p status"
  echo "======================================"
fi
