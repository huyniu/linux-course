#!/usr/bin/env bash
# Nap cau hinh ($1 = truoc | sau) roi kiem tra header bao mat bang curl -I
set -e
case "$1" in
    truoc) src=~/s12/bai3/secure.example.com.truoc ;;
    sau)   src=~/s12/bai3/secure.example.com ;;
esac
sudo cp "$src" /etc/nginx/sites-enabled/secure.example.com
sudo nginx -t -q && sudo systemctl reload nginx && sleep 1

check() {
    curl -sk -I --resolve secure.example.com:443:127.0.0.1 https://secure.example.com/ \
        | grep -iE "^HTTP|^x-frame-options|^x-content-type-options|^strict-transport-security" || true
}

echo "\$ curl -I https://secure.example.com/"
check
echo "\$ curl -I https://secure.example.com/   (backend dang sap -> trang loi 502)"
sudo systemctl stop api-gateway
check
sudo systemctl start api-gateway
