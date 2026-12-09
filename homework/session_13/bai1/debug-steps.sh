#!/usr/bin/env bash
# Sua loi scrape tung buoc. Sau moi buoc: nap lai cau hinh Prometheus va xem trang thai target.
cd ~/s13/bai1

show_target() {
    # Cho toi khi target da duoc scrape it nhat 1 lan (health khac "unknown"), toi da 40 giay
    sleep 3
    for i in $(seq 20); do
        curl -s localhost:9090/api/v1/targets | grep -q '"health":"unknown"' || break
        sleep 2
    done
    curl -s localhost:9090/api/v1/targets | python3 -c '
import json, sys
for t in json.load(sys.stdin)["data"]["activeTargets"]:
    print("   target %s -> %s %s" % (t["scrapeUrl"], t["health"].upper(), t["lastError"]))'
}

apply() {
    # Ghi de NOI DUNG file (giu nguyen inode) de bind mount trong container thay thay doi, roi reload
    cat "$1" > prometheus.yml
    curl -s -X POST localhost:9090/-/reload
}

# Giu ban cau hinh da sua (prometheus.yml trong repo) de dung o buoc 4
[ -f prometheus.fixed.yml ] || cp prometheus.yml prometheus.fixed.yml

# Trang thai ban dau cua UFW: chua mo 8080 cho mang Docker
sudo ufw delete allow from 172.16.0.0/12 to any port 8080 proto tcp >/dev/null 2>&1 || true
cp prometheus.loi.yml prometheus.yml
docker compose up -d --force-recreate 2>&1 | tail -1
sleep 3

echo "[1] Cau hinh cu: targets ['localhost:8080']"
show_target

echo "[2] Doi target sang host.docker.internal:8080 (extra_hosts: host-gateway)"
apply prometheus.buoc2.yml
show_target

echo "[3] UFW chan Docker goi vao Host:8080 -> mo cho mang noi bo cua Docker (172.16.0.0/12)"
sudo ufw allow from 172.16.0.0/12 to any port 8080 proto tcp >/dev/null
show_target

echo "[4] Them metrics_path: /actuator/prometheus"
apply prometheus.fixed.yml
show_target
