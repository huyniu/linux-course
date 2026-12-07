# Bài 4: Tối ưu hóa và Reload cấu hình không gián đoạn

## Cấu hình bổ sung

File [`optimize.conf`](optimize.conf), đặt tại `/etc/nginx/conf.d/optimize.conf`. Các file trong `conf.d/` được `include` trong khối `http {}`, nên áp dụng cho mọi site.

```nginx
# Cho phép upload tới 10MB (mặc định chỉ 1m -> ảnh 3MB bị 413 Request Entity Too Large)
client_max_body_size 10M;

# Nén Gzip trước khi gửi về client
gzip on;
gzip_vary on;
gzip_proxied any;
gzip_comp_level 5;
gzip_min_length 1024;
gzip_types text/plain text/css text/javascript application/javascript
           application/json application/xml image/svg+xml;
```

- `client_max_body_size 10M`: Nginx từ chối body lớn hơn 10MB bằng `413` **trước khi** chuyển tới backend. Có thể đặt riêng cho một `location` (ví dụ chỉ `/api/users/avatar`). Backend Spring Boot cũng phải cho phép kích thước tương ứng: `spring.servlet.multipart.max-file-size=10MB`, `max-request-size=10MB`.
- `gzip_types`: chỉ nén file văn bản. HTML luôn được nén khi bật gzip. Ảnh JPEG/PNG và video đã được nén sẵn, nén lại chỉ tốn CPU.
- `gzip_proxied any`: **bắt buộc** khi nội dung đi qua `proxy_pass`. Mặc định Nginx không nén response lấy từ upstream, nên dù `gzip on` thì JS/CSS/JSON từ ứng dụng vẫn gửi nguyên kích thước.
- Ubuntu đã có `gzip on;` trong `/etc/nginx/nginx.conf`. Khai báo lại trong `conf.d/` sẽ gây lỗi `"gzip" directive is duplicate`, nên tôi comment dòng đó trong `nginx.conf`.

Kết quả (ảnh `bai4_upload_gzip.png`):

| | Trước | Sau |
|---|---|---|
| Upload ảnh 3MB | `413` | `200` |
| Upload ảnh 11MB | `413` | `413`, đúng vì vượt giới hạn 10MB |
| `app.js` gửi về client | 243,890 bytes, không có `Content-Encoding` | **7,165 bytes**, `Content-Encoding: gzip` (giảm ~97%) |

## Quy trình áp dụng an toàn trên production

```bash
sudo nginx -t                  # 1. LUÔN kiểm tra cú pháp trước
sudo systemctl reload nginx    # 2. chỉ reload khi bước 1 thành công
```

Gộp thành một lệnh: `sudo nginx -t && sudo systemctl reload nginx`.

## Bẫy: `restart` hay `reload`?

| | `systemctl restart nginx` | `systemctl reload nginx` |
|---|---|---|
| Cách làm | Dừng hẳn tiến trình master + workers rồi khởi động lại | Gửi tín hiệu `HUP` cho master: đọc cấu hình mới, tạo workers mới, workers cũ phục vụ nốt các kết nối đang có rồi mới thoát |
| Cổng 80/443 | **Đóng** trong lúc dừng → kết nối mới bị từ chối (`Connection refused`) | Không bao giờ đóng |
| Kết nối đang dở | Bị dừng hoặc cắt (tùy chế độ stop) | Được xử lý trọn vẹn |
| Cấu hình mới bị lỗi | Nginx **không khởi động lại được → web sập hoàn toàn** | Master **từ chối cấu hình lỗi và tiếp tục chạy cấu hình cũ** |

Về mặt mạng, `reload` là **zero-downtime**: socket lắng nghe vẫn mở liên tục, chỉ thay workers. Người dùng đang tải trang hoặc upload không bị ngắt.

Trên production **chỉ dùng `reload`** sau khi sửa cấu hình, và chạy **`nginx -t`** trước tiên để bắt lỗi cú pháp. `restart` chỉ dành cho khi thật sự cần, ví dụ sau khi nâng cấp binary Nginx hoặc thay đổi module.

Kiểm chứng (ảnh `bai4_reload_vs_restart.png`, script [`reload_vs_restart.sh`](reload_vs_restart.sh)): trong lúc một khách tải file 5MB và các khách khác gọi trang liên tục (200 request):

- `restart`: **1 request lỗi**, vì cổng 80 đóng trong một khoảng ngắn. Traffic càng đông thì càng nhiều request lỗi.
- `reload`: **0 request lỗi**, file 5MB tải trọn vẹn.
- Thêm file cấu hình thiếu dấu `;`:
  - `nginx -t` báo lỗi ngay;
  - `reload` thất bại nhưng **web vẫn trả 200** (Nginx giữ cấu hình cũ);
  - `restart` làm **Nginx dừng hẳn, web trả lỗi kết nối (000)**.
  - Sửa lỗi, `nginx -t` OK rồi mới khởi động lại.
