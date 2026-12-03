#!/usr/bin/env bash
# Bài tập 2: Tạo user deploy và cài đặt Docker trên VPS Ubuntu 22.04
# Chạy với quyền root trên VPS:  ssh -i ~/.ssh/quickbite_vps_root -p 2222 root@127.0.0.1 'bash -s' < commands.sh

set -euo pipefail

# 1. Tạo user deploy (không đặt mật khẩu: sẽ chỉ đăng nhập bằng SSH key ở Bài 3)
id deploy >/dev/null 2>&1 || adduser --disabled-password --gecos "" deploy

# 2. Cấp quyền sudo cho deploy
usermod -aG sudo deploy
# deploy không có mật khẩu nên cho phép sudo không cần mật khẩu
echo "deploy ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/90-deploy
chmod 440 /etc/sudoers.d/90-deploy
visudo -cf /etc/sudoers.d/90-deploy

# 3. Cài Docker Engine + Docker Compose plugin từ repository chính thức của Docker
apt-get update
apt-get install -y ca-certificates curl gnupg
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    > /etc/apt/sources.list.d/docker.list
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker

# 4. Thêm deploy vào group docker để chạy docker không cần sudo
usermod -aG docker deploy

# 5. Kiểm tra
id deploy
docker --version
docker compose version
