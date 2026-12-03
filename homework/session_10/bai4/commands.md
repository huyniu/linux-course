# Bài tập 4: Cấu hình Firewall UFW

Chạy trên VPS bằng user `deploy` (có sudo), qua SSH: `ssh -i ~/.ssh/quickbite_deploy -p 2222 deploy@127.0.0.1`.

## 1. Bật UFW (mở SSH trước khi enable để không tự khoá mình)

```bash
sudo ufw allow 22/tcp                # mo SSH TRUOC
sudo ufw default deny incoming       # chan moi ket noi den mac dinh
sudo ufw default allow outgoing
sudo ufw allow 8080/tcp              # mo cong ung dung
sudo ufw --force enable
sudo ufw status verbose
```

## 2. Chạy thử Nginx ở cổng 8080 và 8081

```bash
docker run -d --name web8080 -p 8080:80 nginx:alpine
docker run -d --name web8081 -p 8081:80 nginx:alpine
```

Kiểm tra từ máy cá nhân:

```powershell
curl.exe -s -m 5 http://127.0.0.1:8080   # mong doi: truy cap duoc
curl.exe -s -m 5 http://127.0.0.1:8081   # mong doi: bi chan
```

## 3. Phát hiện: cổng 8081 vẫn truy cập được dù UFW không mở

Ảnh: `bai4_truoc_khi_sua.png`. Dù `ufw status` chỉ có `22/tcp` và `8080/tcp`, cổng **8081 vẫn trả về trang Nginx**.

**Nguyên nhân:** khi publish cổng bằng `docker run -p 8081:80`, Docker tự thêm luật iptables:

- bảng `nat`, chain `DOCKER`: DNAT gói đến cổng 8081 sang `172.17.0.x:80` của container;
- chain `FORWARD`: cho phép gói đi tới container.

Gói tới container đi theo đường **FORWARD**, không qua chain **INPUT** mà UFW dùng để lọc `allow/deny`. Vì vậy chính sách `deny incoming` của UFW **không áp dụng** cho cổng mà Docker publish. Đây là lỗ hổng phổ biến khi chạy Docker trên VPS có UFW.

## 4. Cách sửa: luật trong chain `DOCKER-USER`

Docker luôn gọi chain `DOCKER-USER` **trước** các luật của nó, nên đây là nơi đặt chính sách firewall cho container. Tôi thêm khối sau vào cuối `/etc/ufw/after.rules` (file [`ufw-docker-after.rules`](ufw-docker-after.rules)), để luật được nạp cùng UFW và giữ lại sau khi khởi động lại:

```
*filter
:DOCKER-USER - [0:0]
-A DOCKER-USER -i eth0 -m conntrack --ctstate RELATED,ESTABLISHED -j RETURN
-A DOCKER-USER -i eth0 -p tcp -m conntrack --ctorigdstport 8080 -j RETURN
-A DOCKER-USER -i eth0 -j DROP
-A DOCKER-USER -j RETURN
COMMIT
```

- `--ctorigdstport 8080`: sau DNAT cổng đích đã thành `80` (cổng trong container), nên phải so với **cổng gốc** khách gọi tới.
- Chỉ lọc traffic vào từ card mạng ngoài `eth0`. Traffic giữa các container vẫn bình thường.

```bash
sudo tee -a /etc/ufw/after.rules < ufw-docker-after.rules
sudo ufw reload
sudo iptables -S DOCKER-USER
```

Ảnh `bai4_sau_khi_sua.png`: cổng **8080 truy cập được**, cổng **8081 không truy cập được**, đúng với chính sách UFW.

Cách khác: publish cổng chỉ trên `127.0.0.1` (`-p 127.0.0.1:8081:80`) và đặt reverse proxy phía trước, hoặc dùng công cụ `ufw-docker`.
