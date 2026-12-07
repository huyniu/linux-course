# Bài tập 2: Tối ưu Timeout cho Proxy

## Cấu hình sau khi cập nhật

File [`api.example.com`](api.example.com) (cấu hình ban đầu: [`api.example.com.truoc`](api.example.com.truoc)):

```nginx
server {
    listen 80;
    server_name api.example.com;

    location /api/export/ {
        proxy_pass http://127.0.0.1:8080;
        proxy_next_upstream error;

        proxy_connect_timeout 10s;
        proxy_send_timeout    120s;
        proxy_read_timeout    120s;
        send_timeout          120s;
    }
}
```

Chỉ tăng timeout cho `location /api/export/`, không tăng cho toàn bộ server. Các API thường vẫn giữ timeout ngắn, để lỗi được phát hiện nhanh và không giữ kết nối quá lâu.

## Ý nghĩa các thông số timeout

| Chỉ thị | Đo khoảng thời gian | Mặc định | Giá trị |
|---|---|---|---|
| `proxy_connect_timeout` | Thiết lập kết nối TCP tới backend | 60s | `10s`: backend sống thì kết nối ngay, để ngắn để phát hiện backend chết nhanh. Nginx giới hạn tối đa 75s |
| `proxy_send_timeout` | Giữa **2 lần gửi** liên tiếp từ Nginx tới backend (gửi request/body) | 60s | `120s` |
| `proxy_read_timeout` | Giữa **2 lần đọc** liên tiếp từ backend. Với export, đây là thời gian chờ backend trả **byte đầu tiên** | 60s | `120s`: **chính chỉ thị này gây ra 504**, vì backend cần ~90s mới trả kết quả |
| `send_timeout` | Giữa 2 lần gửi liên tiếp từ Nginx **về client** | 60s | `120s` |

Các timeout `send`/`read` tính **khoảng nghỉ giữa hai lần truyền dữ liệu**, không phải tổng thời gian request. Một file lớn tải về liên tục trong 10 phút vẫn không bị ngắt, miễn là không có lần nào im lặng quá 120s.

## Phát hiện thêm khi chạy thật: `localhost` làm backend bị gọi 2 lần

Với cấu hình ban đầu (`proxy_pass http://localhost:8080;`), request không bị ngắt sau 60s như đề mô tả mà **sau 120s**, và backend **nhận request export 2 lần**:

- `localhost` được phân giải thành nhiều địa chỉ (trên VPS là hai bản ghi `127.0.0.1`), nên Nginx coi như có nhiều upstream.
- Hết `proxy_read_timeout` lần đầu, Nginx tự **gửi lại request** sang địa chỉ kế tiếp (`proxy_next_upstream` mặc định là `error timeout`).
- Kết quả: báo cáo bị **xuất 2 lần**, gấp đôi tải cho backend và database, còn người dùng phải chờ 120s mới nhận 504.

Vì vậy cấu hình mới:

- dùng `proxy_pass http://127.0.0.1:8080;`, một địa chỉ duy nhất, không phụ thuộc cách phân giải `localhost`;
- đặt `proxy_next_upstream error;`: chỉ thử lại khi **không kết nối được**, không thử lại khi backend đã nhận request nhưng xử lý lâu.

Về lâu dài, tác vụ nặng như export nên làm **bất đồng bộ**: API trả ngay `202 Accepted` kèm mã job, client hỏi trạng thái hoặc nhận link tải khi xong. Không nên giữ một request HTTP mở 90 giây.

## Kiểm chứng

Ảnh `bai2_timeout.png`. Trên VPS, backend giả lập xử lý `/api/export/report` mất **90 giây**:

| | Kết quả | Backend nhận request |
|---|---|---|
| Trước (không cấu hình timeout) | `504` sau 120s, log `upstream timed out ... while reading response header from upstream` | **2 lần** |
| Sau (timeout 120s, `127.0.0.1`) | `200` sau 90s | **1 lần** |

Script kiểm thử: [`test-timeout.sh`](test-timeout.sh).
