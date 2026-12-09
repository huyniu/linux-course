# Session 13: Giám sát hệ thống với Prometheus

Chạy thật trên VPS Ubuntu 22.04 của Session 10: Prometheus `v3.5.0`, Node Exporter `v1.9.1`, và ứng dụng Spring Boot thật [`ecommerce-api`](ecommerce-api) (Spring Boot 4.2, Actuator, Micrometer, metric tùy chỉnh `ecommerce_orders_placed_total`).

| Bài | Thư mục | Nội dung |
|---|---|---|
| 1 | [`bai1/`](bai1) | Target `DOWN`: `localhost` trong container → `host.docker.internal` + `extra_hosts`, `metrics_path: /actuator/prometheus` |
| 2 | [`bai2/`](bai2) | `actuator` + `micrometer-registry-prometheus`, chỉ expose `health,info,prometheus`, chặn `shutdown/env/heapdump` |
| 3 | [`bai3/`](bai3) | Node Exporter mount `/proc`, `/sys`, `/`, job `node`, không public cổng 9100 |
| 4 | [`bai4/`](bai4) | Compose `ecommerce-api` + `prometheus`, bind mount `prometheus.yml`, nạp lại bằng `POST /-/reload` |

Giao diện Prometheus chỉ publish trên `127.0.0.1:9090` của VPS. Ảnh trang Targets được chụp qua SSH tunnel:

```bash
ssh -L 9090:127.0.0.1:9090 deploy@<VPS>
```
