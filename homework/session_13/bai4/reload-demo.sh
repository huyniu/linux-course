#!/usr/bin/env bash
# Thu nghiem: sua prometheus.yml tren may chu thi Prometheus co tu nhan cau hinh moi khong?
cd ~/s13/bai3 && docker compose down 2>/dev/null
cd ~/s13/bai4
sed -i 's/scrape_interval: .*/scrape_interval: 15s/' prometheus.yml
docker compose up -d --force-recreate 2>&1 | grep -E "Started|Error"
for i in $(seq 40); do curl -s localhost:9090/api/v1/targets | grep -q '"health":"up"' && break; sleep 2; done

interval() { curl -s localhost:9090/api/v1/status/config | grep -o 'scrape_interval: [0-9a-z]*' | head -1; }

echo "== Cum Compose =="
docker compose ps --format "  {{.Service}}: {{.Ports}}"
curl -s localhost:9090/api/v1/targets | python3 -c '
import json, sys
for t in json.load(sys.stdin)["data"]["activeTargets"]:
    print("  target %s -> %s" % (t["scrapeUrl"], t["health"].upper()))'
echo "  Prometheus dang dung: $(interval)"

echo "== 1. Sua file tren may chu thanh 10s (ghi de noi dung, giu inode) =="
sed 's/scrape_interval: .*/scrape_interval: 10s/' prometheus.yml > /tmp/p.yml && cat /tmp/p.yml > prometheus.yml
echo "  Trong container: $(docker exec prometheus grep scrape_interval /etc/prometheus/prometheus.yml | xargs)"
sleep 5
echo "  Cho 5s, KHONG reload -> Prometheus dang dung: $(interval)"
echo "  \$ curl -X POST http://localhost:9090/-/reload"
curl -s -X POST localhost:9090/-/reload
echo "  Sau reload -> Prometheus dang dung: $(interval)"

echo "== 2. Sua bang 'sed -i' thanh 5s (tao file moi -> doi inode) =="
sed -i 's/scrape_interval: .*/scrape_interval: 5s/' prometheus.yml
curl -s -X POST localhost:9090/-/reload
echo "  Trong container: $(docker exec prometheus grep scrape_interval /etc/prometheus/prometheus.yml | xargs)"
echo "  Sau reload -> Prometheus dang dung: $(interval)   (van cu: bind mount 1 file bi gan voi inode cu)"
docker compose restart prometheus 2>&1 | grep -E "Started|Error"
sleep 3
echo "  Sau 'docker compose restart prometheus' -> $(interval)"
