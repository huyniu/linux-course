server {
    listen 443 ssl;
    server_name secure.example.com;

    ssl_certificate /etc/nginx/ssl/server.crt;
    ssl_certificate_key /etc/nginx/ssl/server.key;

    # ---- HTTP Security Headers ----
    # "always": gui header ca voi response loi (4xx, 5xx). Mac dinh add_header chi ap dung cho 2xx/3xx.

    # Chong Clickjacking: chi cho phep trang nay nam trong <iframe> cua chinh domain nay
    add_header X-Frame-Options "SAMEORIGIN" always;

    # Chong MIME-sniffing: trinh duyet phai tin Content-Type, khong tu doan (vd. coi file .txt la script)
    add_header X-Content-Type-Options "nosniff" always;

    # HSTS: trong 1 nam trinh duyet chi truy cap domain nay (va moi subdomain) bang HTTPS
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

    location / {
        proxy_pass http://localhost:8080;
        # Luu y: neu khai bao add_header trong location, cac add_header o cap server se KHONG duoc ke thua
        # -> giu cac header bao mat o cap server va khong dat add_header rieng trong location.
    }
}
