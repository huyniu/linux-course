# Bài 1 (Session 08): Sửa lỗi chia sẻ Docker Socket (DooD)

## Hiện tượng

Job CI chạy trên self-hosted runner (container `quickbite-restaurant-runner`) fail ngay ở bước `docker info` / `docker build`:

```
failed to connect to the docker API at unix:///var/run/docker.sock; check if the path is correct
and if the daemon is running: dial unix /var/run/docker.sock: connect: no such file or directory
```

## Phân tích

- Bên trong container runner chỉ có **Docker CLI**, không có Docker daemon. CLI mặc định nói chuyện với daemon qua Unix socket `/var/run/docker.sock`.
- `docker exec quickbite-restaurant-runner ls -l /var/run/docker.sock` báo **No such file or directory**: trong container không có socket nào.
- Trên máy host, socket có tồn tại: `srw-rw---- root docker /var/run/docker.sock`.
- `docker inspect` cho thấy container **không có mount** nào trỏ tới socket này. Container có filesystem riêng, nên không thấy file của host nếu không mount vào.

Kết luận: runner chưa được chia sẻ socket của Docker daemon trên host.

## Cách sửa

Trong `docker-compose.yml` của runner, mount socket của host vào đúng đường dẫn mặc định mà Docker CLI tìm:

```yaml
volumes:
  - /var/run/docker.sock:/var/run/docker.sock
```

Đây là mô hình **Docker-outside-of-Docker (DooD)**: lệnh `docker` trong job chạy ở container runner, nhưng image và container thực sự được tạo bởi daemon của **máy host**. Vì vậy thư mục làm việc `/tmp/runner` cũng được mount cùng đường dẫn ở host và container, để daemon của host tìm thấy đúng file khi build hoặc mount volume.

Lưu ý bảo mật: quyền vào `docker.sock` tương đương quyền root trên host. Chỉ dùng cho runner tin cậy, và workflow chỉ kích hoạt khi `push`, không kích hoạt với `pull_request` từ fork.

## Kiểm chứng

1. Chạy runner **không** mount socket: job `docker-build` fail ở bước `Docker info` (ảnh `homework/session_08/bai1_error_no_socket.png`).
2. Thêm mount, khởi động lại runner: `docker compose up -d --force-recreate`.
3. `docker exec quickbite-restaurant-runner docker version` trả về `Docker server 29.1.3`.
4. Push lại code: job `docker-build` chạy `docker info` và `docker build` thành công trên self-hosted runner.
