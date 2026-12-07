#!/usr/bin/env bash
# Nap cau hinh ($1 = truoc | sau) roi goi API export mat 90 giay qua Nginx
set -e
case "$1" in
    truoc) src=~/s12/bai2/api.example.com.truoc ;;
    sau)   src=~/s12/bai2/api.example.com ;;
esac
sudo cp "$src" /etc/nginx/sites-enabled/api.example.com
grep -E "^\s*(proxy_pass|proxy_next_upstream|proxy_\w*timeout|send_timeout)" /etc/nginx/sites-enabled/api.example.com
grep -q timeout /etc/nginx/sites-enabled/api.example.com || echo "(khong co chi thi timeout -> mac dinh 60s)"
sudo nginx -t -q && sudo systemctl reload nginx && sleep 1

start=$(date '+%Y-%m-%d %H:%M:%S')
echo "Goi GET /api/export/report (backend xu ly 90 giay)..."
curl -s -o /dev/null -w "=> HTTP %{http_code} sau %{time_total}s\n" -H "Host: api.example.com" "http://127.0.0.1/api/export/report?delay=90"
sleep 1
hits=$(sudo journalctl -u api-gateway --since "$start" --no-pager -q | grep -c "RECEIVED GET /api/export/report" || true)
echo "Backend da nhan request export: $hits lan"
if [ "$1" = truoc ]; then
    sudo grep "upstream timed out" /var/log/nginx/error.log | tail -1 | grep -o "upstream timed out[^,]*"
fi
