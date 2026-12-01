# Bài tập 4: Đẩy Docker Image lên Docker Hub thông qua GitLab CI

File nộp: [`.gitlab-ci.yml`](.gitlab-ci.yml). Đây là bản đầy đủ 3 stage `test → build → dockerize`, bổ sung từ Bài 3 và áp dụng cho project [`../hr-service`](../hr-service).

## Stage `dockerize`

```yaml
dockerize_job:
  stage: dockerize
  image: docker:28
  services:
    - docker:28-dind
  variables:
    DOCKER_TLS_CERTDIR: "/certs"
    IMAGE_NAME: "$DOCKER_USERNAME/hr-service"
  dependencies:
    - build_job
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
  script:
    - echo "$DOCKER_PASSWORD" | docker login -u "$DOCKER_USERNAME" --password-stdin
    - docker build -t "$IMAGE_NAME:$CI_COMMIT_SHORT_SHA" -t "$IMAGE_NAME:latest" .
    - docker push "$IMAGE_NAME:$CI_COMMIT_SHORT_SHA"
    - docker push "$IMAGE_NAME:latest"
```

- **Docker-in-Docker:** image `docker:28` chỉ có Docker CLI. Service `docker:28-dind` cung cấp một Docker daemon riêng cho job. `DOCKER_TLS_CERTDIR` bật TLS giữa CLI và daemon. Tôi ghim phiên bản 28 thay cho `docker:latest` / `docker:dind` để pipeline ổn định, không đổi hành vi khi Docker ra bản mới.
- **Lấy JAR từ artifact:** `dependencies: [build_job]` tải `build/libs/*.jar` của stage `build` về job này. `Dockerfile` chỉ `COPY build/libs/*.jar app.jar`, không build lại mã nguồn.
- **Không hard-code thông tin đăng nhập:** `$DOCKER_USERNAME` và `$DOCKER_PASSWORD` lấy từ CI/CD Variables. `--password-stdin` giữ mật khẩu không xuất hiện trên dòng lệnh hay trong log.
- **Tag:** mỗi lần chạy đẩy 2 tag, `<commit-sha>` để truy vết phiên bản và `latest`.
- `rules` chỉ đẩy image khi chạy trên nhánh mặc định.

## Cấu hình cần làm trên GitLab và Docker Hub

1. **Docker Hub:** tạo repository `hr-service` (public). Vào Account settings → Personal access tokens, tạo token quyền **Read & Write** để dùng thay mật khẩu.
2. **GitLab:** project → Settings → CI/CD → Variables → Add variable:

   | Key | Value | Tùy chọn |
   |---|---|---|
   | `DOCKER_USERNAME` | tên tài khoản Docker Hub | Visibility: Visible |
   | `DOCKER_PASSWORD` | Docker Hub access token | Visibility: **Masked**, bỏ chọn *Protect variable* nếu chạy trên nhánh không protected |

3. Push project `hr-service` (gồm `.gitlab-ci.yml` này ở thư mục gốc) lên GitLab. Pipeline sẽ chạy `test → build → dockerize`.

## Kiểm chứng trên máy

Tôi chạy lại job `dockerize` bằng image `docker:28` với file JAR lấy từ artifact của `build_job` (Bài 3). Kết quả: build được image `demo-user/hr-service` với 2 tag `b8e64e3` và `latest` (ảnh `bai4_dockerize_simulation.png`). Bước `docker login` và `docker push` cần tài khoản Docker Hub thật nên chỉ chạy được trên GitLab sau khi cài Variables.
