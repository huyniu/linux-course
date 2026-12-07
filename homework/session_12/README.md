# Session 12: Hệ thống kiến thức Session 10, 11 (thực hành)

Mọi bài được tái hiện lỗi và sửa **thật** trên VPS Ubuntu 22.04 của Session 10 (Nginx 1.18, Docker, UFW). Ảnh chụp từ PowerShell trên máy cá nhân qua SSH user `deploy`. Ứng dụng backend giả lập: [`../session_11/demo-apps`](../session_11/demo-apps).

| Bài | Thư mục | Nội dung |
|---|---|---|
| 1 | [`bai1/`](bai1) | Lỗi `unexpected "proxy_set_header"`: thiếu `;` sau `proxy_pass` ở dòng 6. `nginx -t` + `reload` |
| 2 | [`bai2/`](bai2) | `504` khi export 90s → `proxy_read_timeout 120s`... Phát hiện thêm: `localhost` khiến backend bị gọi 2 lần |
| 3 | [`bai3/`](bai3) | `X-Frame-Options`, `X-Content-Type-Options`, `Strict-Transport-Security` với `always`, kiểm chứng bằng `curl -I` |
| 4 | [`bai4/`](bai4) | Docker vượt qua UFW với `"8080:8080"`, sửa bằng `"127.0.0.1:8080:8080"` |
