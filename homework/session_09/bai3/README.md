# Bài tập 3: Pipeline CI/CD kết nối PostgreSQL

File nộp: [`.gitlab-ci.yml`](.gitlab-ci.yml). Đây là bản 2 stage của pipeline, áp dụng cho project [`../hr-service`](../hr-service).

## Cấu trúc pipeline

| Stage | Job | Image | Việc làm |
|---|---|---|---|
| `test` | `test_job` | `gradle:8.14-jdk17` | Khởi động service `postgres:14-alpine` chạy song song, chạy `./gradlew test` |
| `build` | `build_job` | `gradle:8.14-jdk17` | Chỉ chạy khi `test` pass, chạy `./gradlew build -x test`, lưu `build/libs/*.jar` làm artifact trong 1 ngày |

## Điểm chính

- `services:` khởi động container PostgreSQL cùng lúc với job. Job gọi tới nó bằng hostname `postgres` (`alias`).
- `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD` được container PostgreSQL đọc để tạo database và tài khoản.
- `SPRING_DATASOURCE_URL=jdbc:postgresql://postgres:5432/hrdb` (cùng username/password) được Spring Boot đọc để kết nối. Dùng tên service `postgres`, không dùng `localhost`.
- GitLab chạy các stage tuần tự, stage sau chỉ chạy khi stage trước thành công, nên JAR chỉ được build khi test pass.
- `build.gradle` tắt task `jar` để `build/libs/` chỉ có 1 file JAR chạy được (không sinh thêm `*-plain.jar`).
- Mật khẩu ở đây chỉ dùng cho database tạm, tồn tại trong lúc test. Thông tin thật phải đặt trong CI/CD Variables (xem Bài 4).

## Kiểm chứng

Tôi chạy lại đúng 2 job bằng Docker trên máy: container `postgres:14-alpine` mang alias `postgres`, đặt cùng network với container `gradle:8.14-jdk17` chạy test. Kết quả:

- `test`: 4 test, 0 lỗi; kết nối thành công tới `PostgreSQL 14.25`.
- `build`: `BUILD SUCCESSFUL`, sinh ra `build/libs/hr-service-0.0.1-SNAPSHOT.jar`.

Ảnh: `bai3_pipeline_simulation.png`.
