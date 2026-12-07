#!/usr/bin/env bash
# So sanh "systemctl restart nginx" va "systemctl reload nginx" khi dang co khach truy cap:
#   - mot khach dang tai file 5MB (toc do 500KB/s, mat khoang 10 giay)
#   - cac khach khac goi trang lien tuc (moi 20ms mot request)
# Giua chung chay lenh restart/reload roi dem so request bi loi.
action=$1
url=http://localhost

# Khach dang tai file lon
curl -s --limit-rate 500K -o /dev/null -w "%{http_code} %{size_download}" "$url/static/video.bin" > /tmp/dl.txt 2>&1 &
dl=$!

# Khach goi trang lien tuc trong ~4 giay
(
    ok=0; fail=0
    for i in $(seq 200); do
        if [ "$(curl -s -o /dev/null -m 2 -w "%{http_code}" "$url/")" = "200" ]; then ok=$((ok+1)); else fail=$((fail+1)); fi
        sleep 0.02
    done
    echo "$ok $fail" > /tmp/loop.txt
) &
loop=$!

sleep 1.5
sudo systemctl "$action" nginx
wait $loop $dl

read -r ok fail < /tmp/loop.txt
read -r code size < /tmp/dl.txt
printf "systemctl %-7s | request thanh cong: %3s, loi: %3s | tai file 5MB: HTTP %s, nhan %s/5242880 bytes\n" \
    "$action" "$ok" "$fail" "$code" "$size"
