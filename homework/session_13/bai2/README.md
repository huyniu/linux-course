# Bài 2: Bật Radar cho Spring Boot (Actuator)

Dự án: [`../ecommerce-api`](../ecommerce-api) (Spring Boot 4.2, Gradle, Java 17).

## 1. Dependency trong `build.gradle`

```groovy
dependencies {
    implementation 'org.springframework.boot:spring-boot-starter-actuator'
    implementation 'org.springframework.boot:spring-boot-starter-webmvc'
    runtimeOnly 'io.micrometer:micrometer-registry-prometheus'
}
```

- `spring-boot-starter-actuator`: các endpoint vận hành (`/actuator/health`, `/actuator/metrics`...) và **Micrometer**, thư viện thu thập metric (CPU, heap, GC, HTTP request...).
- **`micrometer-registry-prometheus`**: bộ "phiên dịch" xuất metric của Micrometer sang **định dạng text của Prometheus**, và tạo endpoint **`/actuator/prometheus`**. Dùng `runtimeOnly` vì code không gọi trực tiếp lớp nào của nó. Phiên bản được Spring Boot quản lý, không cần ghi.

## 2. `application.yml`

```yaml
management:
  endpoints:
    web:
      exposure:
        include: health,info,prometheus
        exclude: shutdown,env,heapdump,threaddump,configprops,beans,loggers
  endpoint:
    shutdown:
      access: none
    health:
      show-details: never
  metrics:
    tags:
      application: ${spring.application.name}
```

- `include`: chỉ mở đúng các endpoint cần cho giám sát. **Không dùng `include: "*"`.**
- `exclude`: chặn rõ ràng các endpoint nguy hiểm. Danh sách này **thắng `include`**, nên kể cả có ai lỡ thêm `"*"` thì chúng vẫn bị đóng:
  - `/actuator/shutdown`: tắt ứng dụng chỉ bằng một request `POST`;
  - `/actuator/env`, `/actuator/configprops`: lộ biến môi trường, chuỗi kết nối DB, key;
  - `/actuator/heapdump`: tải toàn bộ bộ nhớ heap, có thể chứa mật khẩu, token, dữ liệu người dùng.
- `shutdown.access: none`: tắt hẳn endpoint shutdown.
- `metrics.tags.application`: gắn nhãn `application="ecommerce-api"` cho mọi metric, để lọc theo ứng dụng trên Prometheus/Grafana.

Trên production nên đưa Actuator sang **cổng riêng** chỉ nghe nội bộ, ví dụ `management.server.port: 8081` và `management.server.address: 127.0.0.1`, để endpoint giám sát không đi chung cổng với API công khai.

## 3. Bẫy: thiếu dependency nào thì endpoint ra JSON?

Nếu chỉ thêm `spring-boot-starter-actuator`:

- **Không có** `/actuator/prometheus`, gọi vào được `404`.
- Chỉ có `/actuator/metrics/{name}` trả về **JSON** dạng `{"name":"process.cpu.usage","measurements":[...]}`. Prometheus **không đọc được** định dạng này.

Dependency còn thiếu là **`io.micrometer:micrometer-registry-prometheus`**. Có nó, `/actuator/prometheus` trả về định dạng text mà Prometheus cần:

```
# TYPE ecommerce_orders_placed_total counter
ecommerce_orders_placed_total{application="ecommerce-api"} 3.0
jvm_memory_used_bytes{application="ecommerce-api",area="heap",id="G1 Eden Space"} 8388608.0
process_cpu_usage{application="ecommerce-api"} 0.104
```

## Kiểm chứng

Ảnh `bai2_actuator_prometheus.png`, script [`test-actuator.sh`](test-actuator.sh):

| Bản | `/actuator/prometheus` | `/actuator/env` | `/actuator/shutdown` | `/actuator/heapdump` |
|---|---|---|---|---|
| Đầy đủ dependency | **200**, text Prometheus | 404 | 404 | 404 |
| Thiếu `micrometer-registry-prometheus` | **404**, chỉ có `/actuator/metrics` dạng JSON | | | |

Ứng dụng có thêm metric nghiệp vụ tự định nghĩa `ecommerce_orders_placed_total` (số đơn đã tạo, trong [`OrderController`](../ecommerce-api/src/main/java/com/quickbite/ecommerce/OrderController.java)), để thấy cách đưa số liệu kinh doanh lên Prometheus.
