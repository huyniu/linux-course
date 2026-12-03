# Session 10: Triển khai hệ thống lên VPS

## Môi trường VPS

Đề cho phép dùng *local VM* nếu không có tài khoản cloud. Máy dùng làm bài đang bật Hyper-V (cho WSL2/Docker), nên VirtualBox chỉ chạy được qua lớp giả lập rất chậm và VM Ubuntu bị treo khi khởi động. Vì vậy "VPS" được dựng bằng container Ubuntu 22.04 trong thư mục [`vps-sim/`](vps-sim):

- Ubuntu 22.04.5 LTS chạy **systemd** đầy đủ, dịch vụ **OpenSSH**, **UFW** (iptables riêng), **Docker Engine** riêng bên trong.
- Hostname `quickbite-vps`. Như VPS cloud, root đăng nhập bằng SSH key do "nhà cung cấp" gắn sẵn (`provider_key.pub`).
- Truy cập từ máy cá nhân qua `127.0.0.1`: cổng `2222` → SSH (22) của VPS, cổng `8080`/`8081` → cổng 8080/8081 của VPS.

```bash
cd vps-sim && docker compose up -d --build
ssh -i ~/.ssh/quickbite_vps_root -p 2222 root@127.0.0.1
```

Mọi lệnh trong các bài đều là lệnh chạy được nguyên văn trên một VPS Ubuntu 22.04 thật. Trên VPS thật chỉ cần thay `-p 2222 ...@127.0.0.1` bằng `...@<IP public>`.

## Bài tập

| Bài | Thư mục | Nội dung | Ảnh |
|---|---|---|---|
| 1 | [`bai1/`](bai1) | Kết nối SSH vào VPS, xem thông số máy | `bai1_ssh_vps.png` |
| 2 | [`bai2/`](bai2) | Tạo user `deploy` có sudo, cài Docker Engine + Compose, thêm vào group `docker` | `bai2_docker_deploy.png` |
| 3 | [`bai3/`](bai3) | SSH key cho `deploy`, `PermitRootLogin no`, `PasswordAuthentication no` | `bai3_setup.png`, `bai3_root_denied.png` |
| 4 | [`bai4/`](bai4) | UFW chỉ mở 22 và 8080; xử lý việc Docker đi vòng qua UFW | `bai4_truoc_khi_sua.png`, `bai4_sau_khi_sua.png` |
