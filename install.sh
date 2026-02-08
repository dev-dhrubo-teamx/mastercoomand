#!/usr/bin/env bash
set -e

echo "======================================"
echo " SMART MASTER INSTALLER"
echo " Termux | Ubuntu | GitHub Codespace"
echo "======================================"

# -------- ENV DETECTION --------
if command -v pkg >/dev/null 2>&1; then
  ENV="TERMUX"
elif [ "$CODESPACES" = "true" ]; then
  ENV="CODESPACE"
elif command -v apt >/dev/null 2>&1; then
  ENV="UBUNTU"
else
  echo "❌ Unsupported environment"
  exit 1
fi

echo "[*] Detected: $ENV"

# -------- TERMUX MODE --------
if [ "$ENV" = "TERMUX" ]; then
  pkg update -y
  pkg install -y proot-distro curl wget

  if ! proot-distro list | grep -q ubuntu; then
    echo "[+] Installing Ubuntu proot..."
    proot-distro install ubuntu
  fi

  echo "[+] Entering Ubuntu proot..."
  exec proot-distro login ubuntu -- bash -c \
  "curl -fsSL https://raw.githubusercontent.com/dev-dhrubo-teamx/mastercoomand/main/install.sh | bash"
fi

# -------- UBUNTU / CODESPACE MODE --------
if [ "$ENV" = "UBUNTU" ] || [ "$ENV" = "CODESPACE" ]; then

  echo "[+] Running Ubuntu setup..."

  # clean broken repos
  rm -f /etc/apt/sources.list.d/ajenti.list 2>/dev/null || true
  rm -f /etc/apt/sources.list.d/webmin.list 2>/dev/null || true
  sed -i '/ajenti/d;/webmin/d' /etc/apt/sources.list || true

  apt update
  apt upgrade -y

  apt install -y \
    curl wget gnupg2 ca-certificates \
    sudo perl mariadb-client mariadb-server

  # Webmin repo
  curl -fsSL https://download.webmin.com/jcameron-key.asc \
    | gpg --dearmor -o /usr/share/keyrings/webmin.gpg

  echo "deb [signed-by=/usr/share/keyrings/webmin.gpg] \
https://download.webmin.com/download/repository sarge contrib" \
    > /etc/apt/sources.list.d/webmin.list

  apt update
  apt install -y webmin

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
  echo
  echo " 🔑 mysqladmin:"
  echo "   mysqladmin -u root -p status"
  echo
  echo " ⚠️ Notes:"
  echo "   - Codespace: port 10000 forward করতে হবে"
  echo "   - systemd নেই (expected)"
  echo "======================================"
fi
