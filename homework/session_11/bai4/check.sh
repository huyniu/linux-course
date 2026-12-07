#!/usr/bin/env bash
# Kiem tra nhanh: upload anh 3MB / 11MB va kich thuoc app.js khi client chap nhan gzip
url=http://localhost

for f in /tmp/avatar-3MB.jpg /tmp/avatar-11MB.jpg; do
    code=$(curl -s -o /dev/null -w "%{http_code}" -F "avatar=@$f" "$url/api/users/avatar")
    printf "Upload %-22s -> HTTP %s\n" "$(basename "$f")" "$code"
done

raw=$(curl -s -o /dev/null -w "%{size_download}" "$url/static/app.js")
gz=$(curl -s -o /dev/null -w "%{size_download}" -H "Accept-Encoding: gzip" "$url/static/app.js")
enc=$(curl -s -D - -o /dev/null -H "Accept-Encoding: gzip" "$url/static/app.js" | grep -i "^content-encoding" | tr -d "\r")
printf "app.js: khong nen %s bytes | gui ve client %s bytes | %s\n" "$raw" "$gz" "${enc:-Content-Encoding: (khong co)}"
