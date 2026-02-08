#!/data/data/com.termux/files/usr/bin/bash
set -e

echo "======================================"
echo " Termux → Ubuntu proot → Webmin + MySQL"
echo "======================================"

# ---------- Termux setup ----------
pkg update -y
pkg install -y proot-distro curl wget

# ---------- Ubuntu install ----------
if ! proot-distro list | grep -q ubuntu; then
  echo "[+] Installing Ubuntu proot..."
  proot-distro install ubuntu
fi

# ---------- Enter Ubuntu ----------
proot-distro login ubuntu -- bash <<'EOF'
set -e

echo "[+] Inside Ubuntu proot"

# ---------- Sanity check ----------
if ! command -v apt >/dev/null; then
  echo "❌ Not Ubuntu"
  exit 1
fi

# ---------- Clean broken repos ----------
rm -f /etc/apt/sources.list.d/ajenti.list 2>/dev/null || true
rm -f /etc/apt/sources.list.d/webmin.list 2>/dev/null || true
sed -i '/ajenti/d;/webmin/d' /etc/apt/sources.list || true

# ---------- Update system ----------
apt update
apt upgrade -y

# ---------- Base packages ----------
apt install -y \
  curl wget gnupg2 ca-certificates \
  lsb-release sudo perl mariadb-client

# ---------- Webmin repo ----------
curl -fsSL https://download.webmin.com/jcameron-key.asc \
 | gpg --dearmor -o /usr/share/keyrings/webmin.gpg

echo "deb [signed-by=/usr/share/keyrings/webmin.gpg] \
https://download.webmin.com/download/repository sarge contrib" \
> /etc/apt/sources.list.d/webmin.list

apt update

# ---------- Install Webmin ----------
apt install -y webmin

# ---------- Install MariaDB ----------
apt install -y mariadb-server

# ---------- MySQL root password setup ----------
mysql -u root <<MYSQL
ALTER USER 'root'@'localhost'
IDENTIFIED VIA mysql_native_password
USING PASSWORD('root');
FLUSH PRIVILEGES;
MYSQL

# ---------- Info ----------
IP=\$(hostname -I | awk '{print \$1}')

echo "======================================"
echo " ✅ INSTALL COMPLETE"
echo
echo " 🌐 Webmin:"
echo "   https://\$IP:10000"
echo
echo " 👤 Webmin login:"
echo "   user: root"
echo "   pass: Ubuntu root password"
echo
echo " 🗄️ MySQL / MariaDB:"
echo "   user: root"
echo "   pass: root"
echo
echo " 🔑 mysql login:"
echo "   mysql -u root -p"
echo
echo " 🔑 mysqladmin login:"
echo "   mysqladmin -u root -p status"
echo
echo " ⚠️ Notes:"
echo "   - systemd নেই (services manual)"
echo "   - proot environment"
echo "======================================"

EOF
