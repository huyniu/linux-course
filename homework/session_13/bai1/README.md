# Bài 1: Khắc phục lỗi Scrape Metrics

## Cấu hình cũ (lỗi)

```yaml
scrape_configs:
  - job_name: 'backend'
    static_configs:
      - targets: ['localhost:8080']
```

Prometheus báo `State: DOWN`, `Error: connection refused`.

## Phân tích

### 1. Trong container, `localhost` trỏ về đâu?

Mỗi container có **network namespace riêng**. Với Prometheus chạy trong container, `localhost` (`127.0.0.1` / `::1`) là **chính container Prometheus**, không phải máy chủ. Trong container đó không có gì nghe cổng 8080, nên kết nối bị từ chối (`connection refused`). Backend chạy trên **máy chủ (Host)** nằm ở một namespace khác.

Sửa: dùng **`host.docker.internal`**, tên trỏ về máy chủ từ bên trong container.

- Docker Desktop (Windows/macOS) tự có tên này.
- Trên **Linux (VPS) phải tự khai báo** trong `docker-compose.yml`:

  ```yaml
  extra_hosts:
    - "host.docker.internal:host-gateway"   # host-gateway = IP gateway cua mang Docker tren may chu (vd. 172.17.0.1)
  ```

Có thể dùng **IP thật của VPS** thay cho tên này (`targets: ['<IP-VPS>:8080']`), nhưng khi đổi máy chủ sẽ phải sửa lại.

### 2. Bẫy: endpoint metrics của Spring Boot

Mặc định Prometheus gọi **`/metrics`**. Spring Boot không có đường dẫn này: metric được Actuator xuất ở **`/actuator/prometheus`**. Vì vậy **bắt buộc** thêm `metrics_path`, nếu không target sẽ `DOWN` với `server returned HTTP status 404`.

## Cấu hình đã sửa

[`prometheus.yml`](prometheus.yml) và [`docker-compose.yml`](docker-compose.yml):

```yaml
scrape_configs:
  - job_name: 'backend'
    metrics_path: /actuator/prometheus
    static_configs:
      - targets: ['host.docker.internal:8080']
```

## Kiểm chứng trên VPS, sửa từng bước

Backend Spring Boot thật ([`../ecommerce-api`](../ecommerce-api)) chạy **trực tiếp trên host** bằng systemd ở cổng 8080. Prometheus `v3.5.0` chạy trong container. Script: [`debug-steps.sh`](debug-steps.sh). Ảnh `bai1_scrape_debug.png`:

| Bước | Thay đổi | Trạng thái target |
|---|---|---|
| 1 | Cấu hình cũ `localhost:8080` | `DOWN`: `dial tcp [::1]:8080: connect: connection refused` |
| 2 | Đổi sang `host.docker.internal:8080` | `DOWN`: `context deadline exceeded` |
| 3 | Mở UFW cho mạng Docker vào cổng 8080 | `DOWN`: `server returned HTTP status 404` (đang gọi `/metrics`) |
| 4 | Thêm `metrics_path: /actuator/prometheus` | **`UP`** |

**Bước 2 là lỗi phát sinh thêm trên VPS có UFW.** Request từ container vào máy chủ đi qua cổng gateway `172.17.0.1`, tức chain **INPUT** của máy chủ, nên bị chính sách `deny incoming` của UFW chặn và gây timeout. Cách sửa là chỉ cho phép dải mạng nội bộ của Docker vào cổng 8080, Internet vẫn bị chặn:

```bash
sudo ufw allow from 172.16.0.0/12 to any port 8080 proto tcp
```

Ảnh `bai1_prometheus_targets.png`: trang **Status → Target health** của Prometheus, job `backend` **1/1 up**. Ảnh xem qua SSH tunnel `ssh -L 9090:127.0.0.1:9090 deploy@<VPS>`, vì cổng 9090 chỉ publish trên `127.0.0.1`.
