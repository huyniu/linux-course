#!/usr/bin/env bash
# Khoi dong Node Exporter + Prometheus, so sanh so lieu thu duoc voi lenh he thong cua may chu
cd ~/s13/bai1 && docker compose down 2>/dev/null
cd ~/s13/bai3 && docker compose up -d 2>&1 | grep -E "Started|Error"
for i in $(seq 40); do t=$(curl -s localhost:9090/api/v1/targets); [ "$(echo "$t" | grep -o '"health":"up"' | wc -l)" -ge 2 ] && break; sleep 2; done

q() { curl -s localhost:9090/api/v1/query --data-urlencode "query=$1" | python3 -c 'import json,sys; r=json.load(sys.stdin)["data"]["result"]; print(r[0]["value"][1] if r else "-")'; }

echo "== Targets =="
curl -s localhost:9090/api/v1/targets | python3 -c '
import json, sys
for t in json.load(sys.stdin)["data"]["activeTargets"]:
    print("  %-8s %-48s %s" % (t["labels"]["job"], t["scrapeUrl"], t["health"].upper()))'

echo "== Node Exporter (qua Prometheus)  vs  lenh tren may chu =="
printf "  RAM tong  : %s GiB   | free     : %s GiB\n" \
    "$(q 'round(node_memory_MemTotal_bytes/1024^3)')" "$(free -b | awk '/Mem:/{printf "%.0f", $2/1024^3}')"
printf "  So CPU    : %s       | nproc   : %s\n" \
    "$(q 'count(node_cpu_seconds_total{mode="idle"})')" "$(nproc)"
# O du lieu ext4 cua VPS (VPS lab co "/" la overlay, loai filesystem Node Exporter mac dinh bo qua)
printf "  O dia     : %s GiB  | df -BG /var/lib/docker : %s\n" \
    "$(q 'round(node_filesystem_size_bytes{mountpoint="/var/lib/docker"}/1024^3)')" "$(df -BG /var/lib/docker | awk 'NR==2{print $2}')"
printf "  Load 1m   : %s      | uptime  : %s\n" \
    "$(q 'node_load1')" "$(cut -d' ' -f1 /proc/loadavg)"

echo "== Cong 9100 =="
docker ps --filter name=node-exporter --format "  {{.Names}}: {{.Ports}}"
echo -n "  Tu ngoai goi <VPS>:9100 -> "; curl -s -m 3 -o /dev/null -w "%{http_code}\n" http://$(hostname -I | awk '{print $1}'):9100/metrics || echo "khong ket noi duoc"
