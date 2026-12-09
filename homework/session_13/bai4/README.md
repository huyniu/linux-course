# Bài 4: Liên minh Docker Compose (Prometheus + App)

## `docker-compose.yml`

File: [`docker-compose.yml`](docker-compose.yml).

```yaml
services:
  ecommerce-api:
    image: ecommerce-api:1.0
    container_name: ecommerce-api
    restart: unless-stopped
    expose:
      - "8080"                         # KHONG publish ra ngoai

  prometheus:
    image: prom/prometheus:v3.5.0
    container_name: prometheus
    command:
      - --config.file=/etc/prometheus/prometheus.yml
      - --web.enable-lifecycle
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml:ro
    ports:
      - "127.0.0.1:9090:9090"
    depends_on:
      - ecommerce-api
    restart: unless-stopped
```

- **Mạng mặc định**: không khai báo `networks`, Compose tự tạo mạng `<tên-thư-mục>_default` cho cả hai service. Trong mạng này, **tên service là hostname** (DNS nội bộ của Docker). Prometheus gọi `ecommerce-api:8080`.
- **Không lộ cổng nội bộ**: `ecommerce-api` chỉ `expose: 8080` (ghi chú cho người đọc), không có `ports`, nên từ Internet không gọi được ứng dụng hay `/actuator`.
- **Cổng 9090** cho Dev xem dashboard: publish trên `127.0.0.1`, vì Docker publish `0.0.0.0` sẽ vượt qua UFW (Session 12). Dev xem bằng SSH tunnel:

  ```bash
  ssh -L 9090:127.0.0.1:9090 deploy@<VPS>      # roi mo http://localhost:9090
  ```

  Nếu bắt buộc mở thẳng ra Internet thì dùng `"9090:9090"` và **phải** đặt xác thực, vì Prometheus không có đăng nhập.

## `prometheus.yml`

```yaml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'ecommerce-api'
    metrics_path: /actuator/prometheus
    static_configs:
      - targets: ['ecommerce-api:8080']
```

## Nạp file cấu hình từ máy Host vào container

Bằng **bind mount** trong `docker-compose.yml`:

```yaml
volumes:
  - ./prometheus.yml:/etc/prometheus/prometheus.yml:ro
```

Tương đương với lệnh `docker run`:

```bash
docker run -d --name prometheus -p 127.0.0.1:9090:9090 \
  -v "$(pwd)/prometheus.yml:/etc/prometheus/prometheus.yml:ro" \
  prom/prometheus:v3.5.0 --config.file=/etc/prometheus/prometheus.yml --web.enable-lifecycle
```

`:ro` để container chỉ đọc, không sửa được file trên máy chủ.

## Bẫy: sửa `prometheus.yml` trên máy Host, Prometheus có tự nhận không?

**Không.** Prometheus chỉ đọc file cấu hình **lúc khởi động** hoặc khi được yêu cầu **reload**. Có hai cách reload, không cần restart:

```bash
# 1. Qua HTTP API (can co --web.enable-lifecycle trong command)
curl -X POST http://localhost:9090/-/reload

# 2. Gui tin hieu SIGHUP cho tien trinh Prometheus
docker kill --signal=HUP prometheus
```

Reload không làm mất dữ liệu đã thu và không làm gián đoạn giao diện. Nếu cấu hình mới bị lỗi, Prometheus **giữ cấu hình cũ** và ghi lỗi vào log. Có thể kiểm tra trước bằng:

```bash
docker exec prometheus promtool check config /etc/prometheus/prometheus.yml
```

### Phát hiện thêm: bind mount **một file** và lệnh `sed -i` / `vim`

Bind mount một file gắn container với **inode** của file lúc container khởi động. Các công cụ như `sed -i`, `vim`, VS Code thường lưu bằng cách **tạo file mới rồi đổi tên**, tức inode mới. Container vẫn thấy file **cũ**, nên `/-/reload` cũng không nhận thay đổi.

Cách xử lý:

- Sửa bằng cách ghi đè nội dung, giữ inode: `cat file-moi > prometheus.yml`, hoặc dùng `nano`.
- Hoặc sau khi sửa thì chạy `docker compose restart prometheus` để mount lại.
- Tốt nhất: **mount cả thư mục** (`./prometheus:/etc/prometheus:ro`) thay vì một file. Thư mục không bị gắn với inode của từng file bên trong.

## Kiểm chứng

Ảnh `bai4_compose_reload.png`, script [`reload-demo.sh`](reload-demo.sh):

- Cụm có 2 service: `ecommerce-api` chỉ `8080/tcp` (không publish), `prometheus` ở `127.0.0.1:9090`. Target `http://ecommerce-api:8080/actuator/prometheus` là **UP**.
- Đổi `scrape_interval` 15s → 10s trên máy Host: file trong container đã đổi, nhưng **Prometheus vẫn chạy 15s** cho tới khi gọi `POST /-/reload`, sau đó mới là 10s.
- Đổi 10s → 5s bằng `sed -i`: container **vẫn thấy 10s**, reload không tác dụng. Phải `docker compose restart prometheus` mới nhận 5s.

Ảnh `bai4_prometheus_targets.png`: trang Target health, job `ecommerce-api` **1/1 up**.
