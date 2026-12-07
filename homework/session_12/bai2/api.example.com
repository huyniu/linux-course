server {
    listen 80;
    server_name api.example.com;

    location /api/export/ {
        # Dung 127.0.0.1: "localhost" phan giai ra nhieu dia chi, khi timeout Nginx thu lai dia chi ke tiep
        # -> backend bi goi 2 lan va client phai doi gap doi (504 sau 120s thay vi 60s)
        proxy_pass http://127.0.0.1:8080;

        # Khong tu dong goi lai backend khi timeout: export la tac vu nang, goi lai = xuat bao cao 2 lan
        proxy_next_upstream error;

        # Thoi gian toi da de MO ket noi TCP toi backend.
        # Giu ngan: backend song thi ket noi duoc ngay, cho lau chi lam treo request.
        proxy_connect_timeout 10s;

        # Thoi gian toi da giua 2 lan GUI du lieu lien tiep tu Nginx toi backend
        # (vd. khi chuyen request body lon).
        proxy_send_timeout 120s;

        # Thoi gian toi da giua 2 lan DOC du lieu lien tiep tu backend.
        # Day la chi thi gay ra 504 sau 60s mac dinh: backend can 90s moi tra byte dau tien.
        proxy_read_timeout 120s;

        # Thoi gian toi da giua 2 lan gui du lieu tu Nginx ve client.
        send_timeout 120s;
    }
}
