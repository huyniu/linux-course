# Bài tập 3: Cấu hình Header Security

## Cấu hình hoàn chỉnh

File [`secure.example.com`](secure.example.com) (cấu hình cơ sở: [`secure.example.com.truoc`](secure.example.com.truoc)):

```nginx
server {
    listen 443 ssl;
    server_name secure.example.com;

    ssl_certificate /etc/nginx/ssl/server.crt;
    ssl_certificate_key /etc/nginx/ssl/server.key;

    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

    location / {
        proxy_pass http://localhost:8080;
    }
}
```

| Header | Chống | Ý nghĩa |
|---|---|---|
| `X-Frame-Options: SAMEORIGIN` | **Clickjacking** | Chỉ trang cùng domain được nhúng site vào `<iframe>`. Kẻ xấu không phủ được trang lên site của họ để lừa người dùng bấm |
| `X-Content-Type-Options: nosniff` | **MIME-sniffing** | Trình duyệt phải tin `Content-Type` server gửi, không tự đoán. Ví dụ không chạy một file upload `.txt` như JavaScript (một dạng XSS) |
| `Strict-Transport-Security: max-age=31536000; includeSubDomains` | **SSL stripping / downgrade** | Trong 1 năm, trình duyệt **chỉ** dùng HTTPS cho domain này và mọi subdomain. Người dùng gõ `http://` cũng tự chuyển sang `https://` ngay trên trình duyệt |

Hai lưu ý quan trọng:

- **`always`**: mặc định `add_header` chỉ thêm header vào response `200, 201, 204, 206, 301, 302, 303, 304, 307, 308`. Có `always` thì trang lỗi `4xx`/`5xx` cũng có header bảo mật, và chính các trang lỗi hay bị khai thác.
- **Kế thừa**: nếu một `location` có `add_header` riêng, nó **không kế thừa** các `add_header` của cấp `server`. Vì vậy đặt header bảo mật ở cấp `server`, hoặc lặp lại đủ trong từng `location` có `add_header`.
- `includeSubDomains` chỉ nên bật khi **mọi** subdomain đều đã có HTTPS, vì trình duyệt sẽ từ chối truy cập HTTP tới chúng trong suốt `max-age`.

## Kiểm chứng bằng `curl -I`

```bash
curl -I https://secure.example.com/
# Trên máy chủ, khi chưa có DNS / chứng chỉ tự ký:
curl -k -I --resolve secure.example.com:443:127.0.0.1 https://secure.example.com/
```

- `-I`: chỉ lấy header (request `HEAD`).
- `-k`: bỏ qua kiểm tra chứng chỉ (dùng khi test với chứng chỉ tự ký).
- `--resolve`: trỏ tên miền về IP của máy chủ mà không cần sửa DNS.

Ảnh `bai3_security_headers.png`, chạy trên VPS với chứng chỉ tự ký ở `/etc/nginx/ssl/server.crt`:

- **Trước**: `HTTP/2 200` và `HTTP/2 502` đều **không có** header bảo mật nào.
- **Sau**: cả 3 header xuất hiện trên `200`, và **vẫn có trên trang lỗi `502`** khi backend sập, nhờ `always`.

Nginx trả `HTTP/2` vì trên cùng máy chủ có một site khác bật `listen 443 ssl http2`. HTTP/2 được bật theo cổng, không theo từng `server`.

Script kiểm thử: [`test-headers.sh`](test-headers.sh).
