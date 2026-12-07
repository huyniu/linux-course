#!/usr/bin/env bash
# Chay docker compose ($1 = truoc | sau) roi in trang thai cong 8080 tren VPS
cd ~/s12/bai4
docker compose -f docker-compose.truoc.yml down 2>/dev/null
docker compose -f docker-compose.yml down 2>/dev/null
case "$1" in
    truoc) file=docker-compose.truoc.yml ;;
    sau)   file=docker-compose.yml ;;
esac
echo "ports trong $file:$(grep -F '8080:8080"' "$file")"
docker compose -f "$file" up -d 2>&1 | tail -1
sleep 2
docker ps --format "{{.Names}}  {{.Ports}}"
echo -n "UFW cho cong 8080: "; sudo ufw status | grep -q "^8080" && echo "ALLOW" || echo "khong mo (bi chan)"
echo -n "Nginx tren VPS -> 127.0.0.1:8080: HTTP "
curl -s -o /dev/null -w "%{http_code}\n" -H "Host: example.com" http://127.0.0.1/
