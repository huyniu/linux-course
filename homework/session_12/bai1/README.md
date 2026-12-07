# Bài tập 1: Xử lý sự cố sập Nginx

## Thông báo lỗi

```
nginx: [emerg] unexpected "proxy_set_header" in /etc/nginx/sites-enabled/app.conf:7
```

## Dòng lỗi và nguyên nhân

Lỗi nằm ở **dòng 6**: chỉ thị `proxy_pass` **thiếu dấu chấm phẩy `;`** ở cuối.

```nginx
5    location / {
6        proxy_pass http://localhost:8080          <-- thieu ";"
7        proxy_set_header Host $host;               <-- Nginx bao loi o day
8        proxy_set_header X-Real-IP $remote_addr;
```

Mỗi chỉ thị Nginx phải kết thúc bằng `;`. Thiếu dấu này, Nginx coi xuống dòng chỉ là khoảng trắng và đọc tiếp, hiểu thành **một chỉ thị duy nhất**:

```
proxy_pass http://localhost:8080 proxy_set_header Host $host;
```

Đến từ khoá `proxy_set_header` ở dòng 7 thì Nginx thấy cú pháp sai. Vì vậy lỗi được báo ở **dòng 7**, dù chỗ cần sửa là **cuối dòng 6**. Đây là đặc điểm hay gặp: lỗi thiếu `;` luôn bị báo ở dòng **ngay sau** dòng thiếu.

Tùy phiên bản, Nginx diễn đạt lỗi khác nhau. Nginx 1.18 trên VPS báo `invalid number of arguments in "proxy_pass" directive in ...app.conf:7`, vì `proxy_pass` nhận thừa tham số. Cả hai thông báo cùng chỉ về dòng 7 và cùng một nguyên nhân.

## Cách sửa

```nginx
server {
    listen 80;
    server_name example.com;

    location / {
        proxy_pass http://localhost:8080;          # them ";"
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

File đã sửa: [`app.conf`](app.conf). File lỗi gốc: [`app.conf.loi`](app.conf.loi).

## Lệnh kiểm tra và khởi động lại dịch vụ

```bash
sudo nginx -t                    # kiem tra cu phap; phai thay "syntax is ok" va "test is successful"
sudo systemctl reload nginx      # nap cau hinh moi, khong ngat ket noi dang co
```

Gộp an toàn thành một lệnh: `sudo nginx -t && sudo systemctl reload nginx`. Nếu cú pháp sai, bước reload không chạy và Nginx giữ nguyên cấu hình cũ.

Nếu Nginx đã dừng hẳn vì từng `restart` với cấu hình lỗi, thì sau khi `nginx -t` OK chạy `sudo systemctl start nginx` (hoặc `restart`). Xem trạng thái và log lỗi bằng `sudo systemctl status nginx` và `sudo journalctl -u nginx -n 20`.

## Kiểm chứng

Ảnh `bai1_fix_nginx.png`, chạy trên VPS Ubuntu 22.04 (Nginx 1.18):

1. Đặt `app.conf` lỗi vào `sites-enabled/` → `nginx -t` báo lỗi tại `app.conf:7`, `test failed`.
2. `cat -n` cho thấy dòng 6 `proxy_pass http://localhost:8080` không có `;`.
3. Thêm `;` → `nginx -t` OK → `systemctl reload nginx` thành công → `curl -H 'Host: example.com'` nhận phản hồi từ backend cổng 8080.
