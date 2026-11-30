# Bài tập 1: Khắc phục sự cố Pipeline CI/CD cơ bản

## File `.gitlab-ci.yml` bị lỗi

```yaml
stages:
  build_app

build_job:
  stage: build_app
  script:
    - ./gradlew clean build -x test
```

## Phân tích lỗi

### Lỗi 1: Thiếu `image` (nguyên nhân của "command not found")

- Job không khai báo `image`, nên GitLab Runner (Docker executor) chạy job trong **image mặc định** do runner cấu hình. Trên shared runner của GitLab.com đó là một image Ruby, **không có JDK**.
- `./gradlew` là script khởi động Gradle Wrapper, cần lệnh `java` để chạy. Trong container không có Java nên job lỗi ngay ở bước đầu: không tìm thấy lệnh `java` / `JAVA_HOME`.
- Sửa: khai báo image có sẵn JDK 17 và Gradle: `image: gradle:8.14-jdk17`.

### Lỗi 2: `stages` khai báo sai kiểu dữ liệu YAML

- Viết `stages:` rồi xuống dòng `  build_app` (không có dấu `-`) thì YAML hiểu `stages` là một **chuỗi** `"build_app"`.
- GitLab yêu cầu `stages` là **mảng các chuỗi**, nên pipeline bị từ chối ngay khi kiểm tra cú pháp (`stages config should be an array of strings`).
- Sửa: dùng cú pháp danh sách YAML:

```yaml
stages:
  - build_app
```

### Lỗi phụ dễ gặp: `gradlew` không có quyền thực thi

File `gradlew` commit từ Windows thường mất quyền thực thi (mode `100644`) và gây `Permission denied`. Thêm `chmod +x ./gradlew` trong `before_script` để an toàn.

## File đã sửa

Xem `.gitlab-ci.yml` trong cùng thư mục.

## Kiểm chứng

Tôi chạy đúng image `gradle:8.14-jdk17` và đúng các lệnh của job trên project `cicd/user-service`: `./gradlew clean build -x test` kết thúc với `BUILD SUCCESSFUL` (ảnh `bai1_job_simulation.png`).
