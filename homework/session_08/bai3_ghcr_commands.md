# Bài 3: Build và Push image payment-service lên GHCR

Package: https://github.com/users/huyniu/packages/container/package/payment-service

## 1. Tạo Personal Access Token (classic)

GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token.

- Note: `ghcr-payment-service`
- Expiration: 7 ngày (chỉ dùng cho bài tập)
- Scope: chỉ chọn **`write:packages`** (tự kèm `read:packages`). Không cấp `delete:packages`, `workflow`, `admin:*`.

Không dùng mật khẩu chính của tài khoản GitHub để đăng nhập trên terminal: PAT giới hạn được quyền và thời hạn, lộ thì thu hồi riêng token đó.

## 2. Các lệnh đã chạy

```bash
# Đăng nhập GHCR bằng PAT (dán token khi hiện Password:, không gõ token trên dòng lệnh)
docker login ghcr.io -u huyniu

# Build image từ Dockerfile multi-stage của payment-service
cd cicd/payment-service
docker build -t payment-service:1.0.0 .

# Gắn tag theo cấu trúc namespace của GHCR: ghcr.io/<tên-người-dùng>/<tên-image>:<phiên-bản>
docker tag payment-service:1.0.0 ghcr.io/huyniu/payment-service:1.0.0

# Kiểm tra image và đẩy lên registry
docker images | grep payment-service
docker push ghcr.io/huyniu/payment-service:1.0.0
```

Kết quả:

```
The push refers to repository [ghcr.io/huyniu/payment-service]
...
1.0.0: digest: sha256:1628b72ca5d017ae5d6ceea2b80409a30eb8212a4da6ab9d92ee9f0d33b2e2b8 size: 856
```

## 3. Nguyên nhân lỗi `denied: requested access to the resource is denied`

- Chưa `docker login ghcr.io`, hoặc đăng nhập bằng mật khẩu thay vì PAT: GHCR không chấp nhận mật khẩu tài khoản.
- PAT thiếu scope `write:packages`.
- Tag sai namespace, ví dụ `payment-service:1.0.0` (Docker mặc định đẩy lên Docker Hub) hoặc `ghcr.io/<tên-người-khác>/...`.
- Tên image hoặc owner có chữ hoa: GHCR chỉ chấp nhận chữ thường.

## 4. Liên kết package với repo

Dockerfile có dòng:

```dockerfile
LABEL org.opencontainers.image.source=https://github.com/huyniu/linux-course
```

Khi push, GHCR tự gắn package với repo `linux-course`, nên workflow trong repo (Bài 4) đọc được image bằng `GITHUB_TOKEN`.

Ảnh: `bai3_push_ghcr.png`.
