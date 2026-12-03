# Bài tập 3: Tăng cường bảo mật SSH

VPS: `quickbite-vps` (Ubuntu 22.04), SSH tại `127.0.0.1` cổng `2222`.

## 1. Tạo cặp SSH Key trên máy cá nhân (Windows PowerShell)

```powershell
ssh-keygen -t ed25519 -C "deploy@quickbite-vps" -f $HOME\.ssh\quickbite_deploy
```

- `quickbite_deploy`: private key, chỉ nằm trên máy cá nhân, không gửi đi đâu.
- `quickbite_deploy.pub`: public key, chép lên VPS.

## 2. Copy Public Key lên VPS (`~/.ssh/authorized_keys` của user deploy)

Windows không có `ssh-copy-id`, nên đẩy nội dung file `.pub` qua SSH:

```powershell
Get-Content $HOME\.ssh\quickbite_deploy.pub | ssh -i ~/.ssh/quickbite_vps_root -p 2222 root@127.0.0.1 `
  "install -d -m 700 -o deploy -g deploy /home/deploy/.ssh && cat >> /home/deploy/.ssh/authorized_keys && chown deploy:deploy /home/deploy/.ssh/authorized_keys && chmod 600 /home/deploy/.ssh/authorized_keys"
```

Kiểm tra đăng nhập bằng key **trước khi** khoá root, để không tự khoá mình ra ngoài:

```powershell
ssh -i ~/.ssh/quickbite_deploy -p 2222 deploy@127.0.0.1 "whoami"
```

## 3. Cấu hình `/etc/ssh/sshd_config` (chạy trên VPS bằng quyền root)

```bash
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
sed -i -E 's/^#?PermitRootLogin .*/PermitRootLogin no/' /etc/ssh/sshd_config
sed -i -E 's/^#?PasswordAuthentication .*/PasswordAuthentication no/' /etc/ssh/sshd_config
# Ubuntu doc /etc/ssh/sshd_config.d/*.conf truoc; dam bao khong file nao bat lai password
grep -rE "^(PermitRootLogin|PasswordAuthentication)" /etc/ssh/sshd_config /etc/ssh/sshd_config.d/ || true
sshd -t                      # kiem tra cu phap truoc khi khoi dong lai
systemctl restart ssh
sshd -T | grep -E "^(permitrootlogin|passwordauthentication|pubkeyauthentication)"
```

## 4. Thử đăng nhập

```powershell
# deploy + SSH key: thanh cong
ssh -i ~/.ssh/quickbite_deploy -p 2222 deploy@127.0.0.1 "whoami; sudo whoami"

# root, du co dung key cu: bi tu choi
ssh -i ~/.ssh/quickbite_vps_root -p 2222 root@127.0.0.1
# -> root@127.0.0.1: Permission denied (publickey).

# Dang nhap bang mat khau: bi tu choi, server khong con nhan password
ssh -o PubkeyAuthentication=no -o PreferredAuthentications=password -p 2222 deploy@127.0.0.1
# -> deploy@127.0.0.1: Permission denied (publickey).
```

Kết quả: chỉ còn cách đăng nhập bằng SSH key của user thường. Ai dò mật khẩu sẽ bị từ chối ngay từ bước xác thực, và tài khoản root không đăng nhập trực tiếp được nữa. Việc quản trị đi qua `deploy` + `sudo`.

Ảnh: `bai3_setup.png` (tạo key, copy key, sửa cấu hình) và `bai3_root_denied.png` (deploy đăng nhập được, root và mật khẩu bị từ chối).
