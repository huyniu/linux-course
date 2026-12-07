# Bài 2: Định tuyến Request đến API Gateway

File cấu hình: [`default`](default) (`/etc/nginx/sites-available/default`).

```nginx
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name domain.com www.domain.com;

    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_http_version 1.1;

    location /api/ {
        proxy_pass http://127.0.0.1:8080;     # Backend API Gateway
    }

    location / {
        proxy_pass http://127.0.0.1:3000;     # Frontend React
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

## Cách định tuyến

- Nginx chọn `location` có **tiền tố dài nhất** khớp với URI: `/api/orders` khớp `/api/` (dài hơn `/`) nên đi tới **8080**. `/`, `/about`, `/products` chỉ khớp `/` nên đi tới **3000**.
- `proxy_pass http://127.0.0.1:8080;` **không có** dấu `/` cuối, nên URI được giữ nguyên: `/api/orders` → `http://127.0.0.1:8080/api/orders`. Nếu viết `proxy_pass http://127.0.0.1:8080/;` thì Nginx sẽ cắt tiền tố `/api/`, thành `/orders`.
- Lưu ý: khi một `location` có `proxy_set_header` riêng (`Upgrade`, `Connection`), nó **không kế thừa** các `proxy_set_header` ở cấp `server` nữa. Vì vậy `location /` khai báo lại đủ các header.

## Các header giữ lại

| Header | Giá trị | Backend dùng để |
|---|---|---|
| `Host` | `$host`, tên miền người dùng gọi | Sinh URL tuyệt đối, chọn tenant theo domain. Thiếu header này backend thấy `127.0.0.1:8080` |
| `X-Real-IP` | `$remote_addr`, IP kết nối tới Nginx | Ghi log, giới hạn tần suất theo IP, chống gian lận |
| `X-Forwarded-For` | `$proxy_add_x_forwarded_for`, chuỗi IP qua các proxy, IP người dùng đứng đầu | Như trên, khi có nhiều tầng proxy/CDN |
| `X-Forwarded-Proto` | `$scheme` (`http`/`https`) | Biết request gốc là HTTPS để tạo redirect/cookie `Secure` đúng |

## Bẫy: vì sao phải truyền `X-Forwarded-For`?

Reverse proxy **mở một kết nối TCP mới** tới backend. Với backend, bên kết nối tới nó là **Nginx**, không phải người dùng. Nếu không truyền `X-Forwarded-For`/`X-Real-IP`, backend sẽ thấy **mọi request đều đến từ IP của Nginx, `127.0.0.1`**. Hậu quả:

- Log truy cập, thống kê, audit đều ghi `127.0.0.1`, không truy vết được người dùng.
- Rate limit theo IP chặn nhầm tất cả mọi người, vì cùng "một IP".
- Chặn IP độc hại, giới hạn theo quốc gia, phát hiện gian lận đều không hoạt động.

Trong Spring Boot, đặt `server.forward-headers-strategy=native` (hoặc `framework`) để `request.getRemoteAddr()` trả về IP lấy từ `X-Forwarded-For`. Chỉ tin header này khi request thật sự đi qua proxy của mình, vì người dùng có thể tự gửi header giả.

## Kiểm chứng

Ảnh `bai2_routing_headers.png`. Người dùng ở máy `172.22.0.1` gọi VPS `172.22.0.2` cổng 80:

- `/api/orders` → `api-gateway`; `/about` → `frontend`.
- **Có** header: backend nhận `X-Real-IP` và `X-Forwarded-For` = `172.22.0.1` (IP thật của người dùng), `Host` = `172.22.0.2`.
- **Bỏ** các `proxy_set_header`: `X-Real-IP` và `X-Forwarded-For` rỗng. Backend chỉ biết `client_addr` = `127.0.0.1`, tức IP của Nginx, và `Host` = `127.0.0.1:8080`.
