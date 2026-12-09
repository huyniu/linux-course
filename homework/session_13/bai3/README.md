# Bài 3: Khám sức khỏe máy chủ với Node Exporter

## `docker-compose.yml`

File đầy đủ: [`docker-compose.yml`](docker-compose.yml).

```yaml
services:
  node-exporter:
    image: prom/node-exporter:v1.9.1
    command:
      - --path.procfs=/host/proc
      - --path.sysfs=/host/sys
      - --path.rootfs=/rootfs
      - --collector.filesystem.mount-points-exclude=^/(sys|proc|dev|host|etc)($$|/)
    volumes:
      - /proc:/host/proc:ro
      - /sys:/host/sys:ro
      - /:/rootfs:ro
    pid: host
    restart: unless-stopped
    expose:
      - "9100"            # KHONG dung "ports": khong mo 9100 ra ngoai
```

### Vì sao phải mount `/proc`, `/sys`, `/`?

Node Exporter đọc mọi thông số từ **các file của kernel Linux**:

| Volume | Chứa gì | Node Exporter đọc |
|---|---|---|
| `/proc` → `/host/proc` | Hệ thống file ảo của kernel: `/proc/meminfo`, `/proc/stat`, `/proc/loadavg`, `/proc/net/dev`... | RAM, CPU, load average, mạng, tiến trình |
| `/sys` → `/host/sys` | Thông tin thiết bị và phần cứng | Ổ đĩa, card mạng, nhiệt độ, CPU frequency |
| `/` → `/rootfs` | Hệ thống file gốc của máy chủ | Dung lượng **ổ cứng thật** (`node_filesystem_*`) |

Nếu không mount, Node Exporter đọc `/proc`, `/sys`, `/` **của chính container**: ổ đĩa là lớp filesystem của container, tiến trình chỉ thấy chính nó, mạng là card ảo của container. Như vậy là đo container, không phải VPS. Tham số `--path.procfs/sysfs/rootfs` chỉ cho Node Exporter đọc ở thư mục đã mount. Mount `:ro` (chỉ đọc) để container không sửa được gì trên máy chủ. `pid: host` cho phép thấy tiến trình của máy chủ.

## `prometheus.yml`: job `node`

```yaml
scrape_configs:
  - job_name: 'node'
    static_configs:
      - targets: ['node-exporter:9100']
```

Prometheus và Node Exporter nằm cùng mạng của Compose, nên gọi nhau bằng **tên service** `node-exporter`. File đầy đủ (kèm job `backend` của Bài 1): [`prometheus.yml`](prometheus.yml).

## Bẫy: cổng mặc định và rủi ro khi public

- Node Exporter chạy ở cổng **`9100`**.
- **Có rủi ro lớn** nếu mở `9100` ra Internet mà không có xác thực. `/metrics` **không có mật khẩu** và lộ rất nhiều thông tin để trinh sát tấn công:
  - phiên bản kernel và hệ điều hành (`node_uname_info`), từ đó tra ra lỗ hổng chưa vá;
  - danh sách ổ đĩa, mount point, card mạng, IP nội bộ;
  - mức tải CPU/RAM theo thời gian thực, để biết khi nào máy yếu nhất mà tấn công DoS;
  - ngoài ra, ai cũng có thể gọi liên tục để làm nặng máy.
- Ngoài ra, `"9100:9100"` trong Docker **vượt qua UFW** (Session 12, Bài 4).

Cách bảo vệ:

1. **Không publish cổng** (`expose` thay vì `ports`) khi Prometheus chạy cùng mạng Docker, như cấu hình trên.
2. Nếu Prometheus ở máy khác: publish trên `127.0.0.1` rồi đi qua VPN/SSH tunnel, hoặc chỉ cho phép đúng IP máy Prometheus.
3. Bật **Basic Auth + TLS** của Node Exporter bằng `--web.config.file`, hoặc đặt sau Nginx có xác thực.

## Kiểm chứng

Ảnh `bai3_node_exporter.png`, script [`check-node.sh`](check-node.sh). Số liệu Node Exporter thu qua Prometheus **khớp với lệnh trên máy chủ**:

| | Node Exporter | Lệnh trên VPS |
|---|---|---|
| RAM tổng | 8 GiB | `free`: 8 GiB |
| Số CPU | 16 | `nproc`: 16 |
| Ổ dữ liệu | 1007 GiB | `df`: 1007G |
| Load 1 phút | 0.04 | `/proc/loadavg`: 0.04 |

- Cổng 9100 chỉ ở dạng `9100/tcp` (không publish). Từ ngoài gọi `<VPS>:9100` thì **không kết nối được**.
- Ảnh `bai3_prometheus_targets.png`: Prometheus có 2 job `backend` và `node`, cả hai **UP**.
- VPS lab là container nên `/` dùng filesystem `overlay`, loại mà Node Exporter mặc định bỏ qua. Vì vậy bài so sánh ổ dữ liệu ext4 `/var/lib/docker`. Trên VPS thật, `/` là ext4/xfs và hiện bình thường.
