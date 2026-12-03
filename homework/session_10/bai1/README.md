# Bài tập 1: Khởi tạo và kết nối VPS

## Thông số VPS

| Mục | Giá trị |
|---|---|
| Hostname | `quickbite-vps` |
| Hệ điều hành | Ubuntu 22.04.5 LTS |
| Kiến trúc | x86-64 |
| Truy cập SSH | `127.0.0.1`, cổng `2222` |
| Xác thực ban đầu | SSH key của root (`~/.ssh/quickbite_vps_root`) do "nhà cung cấp" gắn sẵn |

Cách dựng VPS: xem [`../README.md`](../README.md) và thư mục [`../vps-sim`](../vps-sim).

## Kết nối SSH từ PowerShell trên máy cá nhân

```powershell
ssh -i ~/.ssh/quickbite_vps_root -p 2222 root@127.0.0.1
```

Ảnh `bai1_ssh_vps.png`: đăng nhập thành công với `root`, kèm thông số máy (OS, kernel, CPU, RAM, ổ đĩa, IP).

Container dùng chung CPU/RAM với máy chủ WSL nên hiển thị 16 vCPU và 7.6 GB RAM. Muốn giới hạn như một gói VPS thật thì thêm `cpus: 2` và `mem_limit: 2g` vào `vps-sim/docker-compose.yml`.
