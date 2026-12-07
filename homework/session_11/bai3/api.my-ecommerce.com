# /etc/nginx/sites-available/api.my-ecommerce.com
# Bai 3: HTTPS voi chung chi Let's Encrypt cho api.my-ecommerce.com
# Kich hoat: sudo ln -s /etc/nginx/sites-available/api.my-ecommerce.com /etc/nginx/sites-enabled/

# 1. Cong 80: chuyen huong moi request HTTP sang HTTPS (301 = vinh vien)
server {
    listen 80;
    listen [::]:80;
    server_name api.my-ecommerce.com;

    # Certbot dung duong dan nay de xac minh quyen so huu domain (HTTP-01) khi gia han
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        return 301 https://$host$request_uri;
    }
}

# 2. Cong 443: phuc vu HTTPS va proxy toi API Gateway
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name api.my-ecommerce.com;

    # Chung chi do Certbot cap, luu theo ten domain
    ssl_certificate     /etc/letsencrypt/live/api.my-ecommerce.com/fullchain.pem;  # chung chi + chuoi CA trung gian
    ssl_certificate_key /etc/letsencrypt/live/api.my-ecommerce.com/privkey.pem;    # khoa rieng, chi root doc duoc

    # Cau hinh TLS an toan
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 1d;

    # Bat buoc trinh duyet dung HTTPS cho domain nay trong 1 nam
    add_header Strict-Transport-Security "max-age=31536000" always;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;   # = https, de backend biet request goc la HTTPS
    }
}
