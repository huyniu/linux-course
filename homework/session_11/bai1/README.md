# Bài 1: Cấu hình Nginx Reverse Proxy cơ bản

File cấu hình: [`default`](default), đặt tại `/etc/nginx/sites-available/default` (Ubuntu đã symlink sang `sites-enabled/`).

```nginx
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name domain.com www.domain.com;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

Áp dụng:

```bash
sudo nginx -t                 # kiểm tra cú pháp trước
sudo systemctl reload nginx   # nạp cấu hình mới, không cắt kết nối đang có
```

## Ý nghĩa của `proxy_pass`

`proxy_pass http://127.0.0.1:3000;` biến Nginx thành **reverse proxy**:

1. Người dùng gọi `http://domain.com/products` (cổng 80 mặc định). Họ chỉ nói chuyện với Nginx.
2. Nginx mở một kết nối HTTP **mới** tới ứng dụng React ở `127.0.0.1:3000` và gửi request `GET /products`.
3. Ứng dụng trả lời cho Nginx, Nginx chuyển câu trả lời lại cho người dùng.

Người dùng không cần biết, và không thể gọi thẳng, cổng 3000. Ứng dụng chỉ nghe trên `127.0.0.1`, mọi truy cập đều qua Nginx.

- Vì `proxy_pass` không có phần đường dẫn (không có `/` sau cổng), nên URI gốc `/products` được chuyển nguyên vẹn.
- Dùng `127.0.0.1` thay vì `localhost`: `localhost` có thể phân giải ra cả `::1` (IPv6). Ứng dụng chỉ nghe IPv4, nên Nginx thử `::1` thất bại rồi mới thử `127.0.0.1`.
- Các `proxy_set_header` giữ lại tên miền và IP thật của người dùng cho ứng dụng (xem Bài 2).

## Bẫy: ứng dụng ở cổng 3000 bị sập thì Nginx trả về gì?

**`502 Bad Gateway`.** Nginx vẫn chạy và nhận request, nhưng không kết nối được tới upstream. Lỗi được ghi trong `/var/log/nginx/error.log`:

```
connect() failed (111: Connection refused) while connecting to upstream
```

Phân biệt với các mã gần giống:

| Mã | Khi nào |
|---|---|
| `502 Bad Gateway` | Không kết nối được upstream (tiến trình chết, sai cổng) hoặc upstream trả về phản hồi hỏng |
| `504 Gateway Timeout` | Kết nối được nhưng upstream xử lý quá lâu, vượt `proxy_read_timeout` (mặc định 60s) |
| `503 Service Unavailable` | Không còn upstream nào khả dụng (ví dụ mọi server trong `upstream` bị đánh dấu down) hoặc bị giới hạn tải |

Ảnh `bai1_reverse_proxy.png`, chạy trên VPS của Session 10:

- `nginx -t` OK, `curl http://localhost/products` trả `200` từ ứng dụng frontend (cổng 3000).
- Sau `systemctl stop frontend`: Nginx trả `502 Bad Gateway`, log có `connect() failed (111 ...) while connecting to upstream`.
