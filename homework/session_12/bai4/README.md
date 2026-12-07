# Bài tập 4: Tích hợp UFW và Docker

## `docker-compose.yml` mới

```yaml
services:
  backend:
    image: my-spring-boot-app:latest
    ports:
      - "127.0.0.1:8080:8080"
    restart: unless-stopped
```

File: [`docker-compose.yml`](docker-compose.yml). File cũ: [`docker-compose.truoc.yml`](docker-compose.truoc.yml).

Thay đổi duy nhất là cú pháp port: **`"<IP máy chủ>:<cổng máy chủ>:<cổng container>"`**. Dòng `version: '3'` đã bị bỏ, vì Docker Compose v2 không còn dùng trường này.

## Vì sao `"8080:8080"` vượt qua UFW?

- `"8080:8080"` tương đương `"0.0.0.0:8080:8080"`: Docker publish cổng trên **mọi** địa chỉ IP của máy chủ, kể cả IP public.
- Để làm việc đó, Docker tự thêm luật **iptables**: DNAT trong bảng `nat` (chain `DOCKER`) và cho phép trong chain `FORWARD`.
- Gói tin tới container được DNAT rồi đi theo đường **FORWARD**. Gói tin không đi qua chain **INPUT**, nơi UFW lọc các luật `allow`/`deny` cho máy chủ.
- Vì vậy dù `ufw` không mở 8080 (mặc định `deny incoming`), người ngoài vẫn gọi được `<IP-public>:8080`.

## Port mapping `127.0.0.1:8080:8080` ngăn truy cập trái phép thế nào?

- Docker chỉ publish cổng trên địa chỉ **loopback** `127.0.0.1`. Luật DNAT chỉ khớp với gói tin có đích `127.0.0.1:8080`, và chỉ tiến trình **chạy trên chính máy chủ** mới gửi được tới địa chỉ này.
- Gói tin từ Internet tới `<IP-public>:8080` không khớp luật DNAT nào, không có gì nghe ở cổng đó trên IP public, và bị chính sách `deny incoming` của UFW chặn.
- Nginx chạy trên cùng máy chủ vẫn `proxy_pass http://127.0.0.1:8080` bình thường. **Nginx trở thành cửa vào duy nhất** (cổng 80/443), nơi có HTTPS, header bảo mật, giới hạn kích thước và timeout.

Mô hình đúng:

```
Internet ──> 80/443 (UFW allow) ──> Nginx ──> 127.0.0.1:8080 ──> container backend
Internet ──> 8080 ──X  (không có gì publish trên IP public, UFW deny)
```

Giải pháp bổ sung (phòng thủ nhiều lớp):

- Đặt luật trong chain `DOCKER-USER` (Docker gọi chain này **trước** luật của nó), như Session 10, để UFW kiểm soát cả cổng Docker publish.
- Nếu Nginx cũng chạy trong Docker, cho Nginx và backend vào **cùng một network** và **không publish** cổng backend. Nginx gọi `http://backend:8080` qua DNS nội bộ.

## Kiểm chứng

Ảnh `bai4_docker_ufw.png`, chạy trên VPS. UFW chỉ mở 22/80/443, cổng 8080 **không** được mở:

| | `ports` | Docker publish | Nginx trên VPS → 127.0.0.1:8080 | Người ngoài → VPS:8080 |
|---|---|---|---|---|
| Trước | `"8080:8080"` | `0.0.0.0:8080->8080/tcp` | 200 | **200**, vượt qua UFW |
| Sau | `"127.0.0.1:8080:8080"` | `127.0.0.1:8080->8080/tcp` | 200 | **Không kết nối được** |

`my-spring-boot-app:latest` trong bài lab là một image nhỏ (`traefik/whoami`) lắng nghe cổng 8080, thay cho ứng dụng Spring Boot thật. Script kiểm thử: [`test-ports.sh`](test-ports.sh).
