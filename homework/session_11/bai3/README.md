# Bài 3: Bảo mật bằng HTTPS với Let's Encrypt

## 1. Cài đặt Certbot và plugin Nginx (Ubuntu)

```bash
sudo apt update
sudo apt install -y certbot python3-certbot-nginx
certbot --version
```

Trước khi xin chứng chỉ, cần có:

- Bản ghi DNS `A` của `api.my-ecommerce.com` trỏ về **IP public** của VPS.
- Cổng 80 và 443 mở trên firewall: `sudo ufw allow 'Nginx Full'` (hoặc `allow 80/tcp` + `allow 443/tcp`).
- Một `server` block có `server_name api.my-ecommerce.com;` trong Nginx, để plugin biết sửa block nào.

## 2. Lệnh cấp SSL và tự cấu hình Nginx

```bash
sudo certbot --nginx -d api.my-ecommerce.com \
     --redirect -m admin@my-ecommerce.com --agree-tos --no-eff-email
```

- `--nginx`: dùng plugin Nginx. Certbot tạm thêm `location /.well-known/acme-challenge/` để Let's Encrypt kiểm tra quyền sở hữu domain (HTTP-01). Sau đó tự thêm `listen 443 ssl`, `ssl_certificate`, `ssl_certificate_key` vào `server` block.
- `--redirect`: tự thêm chuyển hướng HTTP → HTTPS (301).
- Chứng chỉ được lưu ở `/etc/letsencrypt/live/api.my-ecommerce.com/`.

## 3. Cấu hình HTTPS viết tay (cổng 443)

File đầy đủ: [`api.my-ecommerce.com`](api.my-ecommerce.com).

```nginx
server {
    listen 80;
    server_name api.my-ecommerce.com;
    location /.well-known/acme-challenge/ { root /var/www/certbot; }
    location / { return 301 https://$host$request_uri; }        # HTTP -> HTTPS
}

server {
    listen 443 ssl http2;
    server_name api.my-ecommerce.com;

    ssl_certificate     /etc/letsencrypt/live/api.my-ecommerce.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.my-ecommerce.com/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    add_header Strict-Transport-Security "max-age=31536000" always;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

- `ssl_certificate` trỏ tới **`fullchain.pem`**: chứng chỉ của domain **kèm chứng chỉ CA trung gian**. Nếu chỉ dùng `cert.pem`, một số trình duyệt và client (Android, Java, curl) báo lỗi vì không dựng được chuỗi tin cậy.
- `ssl_certificate_key` trỏ tới **`privkey.pem`**: khóa riêng, chỉ `root` đọc được. Tuyệt đối không commit lên Git.
- Các file trong `live/` là symlink tới phiên bản mới nhất trong `archive/`, nên khi gia hạn **không cần sửa cấu hình Nginx**.

## 4. Bẫy: chứng chỉ chỉ có hạn 90 ngày, tự gia hạn thế nào?

Gói `certbot` trên Ubuntu đã cài sẵn cơ chế tự gia hạn: **systemd timer** `certbot.timer`.

```bash
systemctl list-timers certbot.timer      # xem lan chay ke tiep
systemctl cat certbot.timer              # OnCalendar=*-*-* 00,12:00:00, RandomizedDelaySec=43200
systemctl cat certbot.service            # ExecStart=/usr/bin/certbot -q renew
sudo systemctl enable --now certbot.timer
```

- Timer chạy `certbot -q renew` **2 lần mỗi ngày**, có độ trễ ngẫu nhiên để không dồn tải lên Let's Encrypt.
- `certbot renew` chỉ gia hạn chứng chỉ **còn dưới 30 ngày**, nên chạy thường xuyên cũng không sao.
- Khi dùng plugin `--nginx`, Certbot tự nạp lại Nginx sau khi gia hạn. Nếu cấp bằng `--webroot`/`certonly`, thêm hook để Nginx nạp chứng chỉ mới:

```bash
echo -e '#!/bin/sh\nsystemctl reload nginx' | sudo tee /etc/letsencrypt/renewal-hooks/deploy/reload-nginx.sh
sudo chmod +x /etc/letsencrypt/renewal-hooks/deploy/reload-nginx.sh
```

Kiểm tra quy trình gia hạn mà không thật sự đổi chứng chỉ:

```bash
sudo certbot renew --dry-run
```

Nếu không dùng systemd, viết cronjob tương đương (`sudo crontab -e`):

```cron
# 03:00 va 15:00 moi ngay; chi gia han khi sap het han, gia han xong thi reload Nginx
0 3,15 * * * certbot renew --quiet --deploy-hook "systemctl reload nginx"
```

Gói certbot cũng cài sẵn `/etc/cron.d/certbot`. File này chỉ chạy khi máy **không** dùng systemd, để không gia hạn trùng với timer.

## Kiểm chứng trên VPS (Session 10)

Ảnh `bai3_https_certbot.png`:

- Đã cài thật `certbot 1.21.0` và `python3-certbot-nginx`.
- Lệnh `certbot --nginx -d api.my-ecommerce.com` **không chạy được trong bài lab**: Let's Encrypt phải truy cập được domain qua Internet, mà VPS lab không có domain và IP public. Để kiểm tra cấu hình Nginx ở trên, tôi đặt một **chứng chỉ tự ký** (`openssl req -x509 ...`) vào đúng `/etc/letsencrypt/live/api.my-ecommerce.com/`. Kết quả:
  - `nginx -t` OK;
  - `http://` → **301** sang `https://api.my-ecommerce.com/api/orders`;
  - `https://` → **HTTP/2 200**, có header `Strict-Transport-Security`, backend nhận `X-Forwarded-Proto: https`.
- `certbot.timer` đang hoạt động, lần chạy kế tiếp sau vài giờ, chạy `certbot -q renew`.

Trên VPS thật có domain, chỉ cần xoá thư mục chứng chỉ tự ký và chạy lệnh `certbot --nginx` ở mục 2.
