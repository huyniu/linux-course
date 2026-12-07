#!/usr/bin/env bash
# Cai Nginx va 2 ung dung gia lap tren VPS (chay bang sudo):
#   - frontend    : cong 3000 (dong vai ung dung React)
#   - api-gateway : cong 8080 (dong vai Backend API Gateway)
# Ca hai chi nghe tren 127.0.0.1: nguoi dung ben ngoai phai di qua Nginx.
set -euo pipefail

apt-get update -qq
apt-get install -y -qq nginx python3 >/dev/null

install -d /opt/demo-apps
install -m 755 echo_app.py /opt/demo-apps/echo_app.py

for app in frontend:3000 api-gateway:8080; do
    name=${app%%:*}; port=${app##*:}
    cat > /etc/systemd/system/$name.service <<EOF
[Unit]
Description=Demo $name (port $port)
After=network.target

[Service]
ExecStart=/usr/bin/python3 /opt/demo-apps/echo_app.py $name $port
Restart=on-failure
User=www-data

[Install]
WantedBy=multi-user.target
EOF
done

systemctl daemon-reload
systemctl enable --now frontend api-gateway nginx
systemctl is-active frontend api-gateway nginx
