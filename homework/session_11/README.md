# Session 11: Reverse Proxy với Nginx trong môi trường production

Mọi cấu hình đều được chạy thật trên VPS Ubuntu 22.04 của Session 10 (Nginx 1.18). Ảnh chụp từ PowerShell trên máy cá nhân, thao tác qua SSH với user `deploy`.

Ứng dụng giả lập ([`demo-apps/`](demo-apps)), chạy bằng systemd và chỉ nghe trên `127.0.0.1`:

- `frontend`, cổng **3000**: đóng vai ứng dụng React, phục vụ cả `/static/app.js`.
- `api-gateway`, cổng **8080**: đóng vai Backend API Gateway.
- Cả hai trả về JSON gồm tên dịch vụ, đường dẫn và các header nhận được, để thấy Nginx định tuyến và chuyển header thế nào.

| Bài | Thư mục | Nội dung |
|---|---|---|
| 1 | [`bai1/`](bai1) | Proxy cổng 80 → 3000, ý nghĩa `proxy_pass`, lỗi **502** khi app sập |
| 2 | [`bai2/`](bai2) | `/api/` → 8080, còn lại → 3000, giữ `Host`/`X-Real-IP`/`X-Forwarded-For` |
| 3 | [`bai3/`](bai3) | Certbot + HTTPS cho `api.my-ecommerce.com`, redirect HTTP→HTTPS, tự gia hạn |
| 4 | [`bai4/`](bai4) | `client_max_body_size 10M`, Gzip, `nginx -t` + `reload` không gián đoạn |
