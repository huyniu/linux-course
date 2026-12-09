#!/usr/bin/env bash
# Kiem tra endpoint Actuator cua ecommerce-api (cong 8080) va ban thieu micrometer-registry-prometheus (cong 8090)
APP=http://localhost:8080

curl -s -X POST $APP/api/orders >/dev/null; curl -s -X POST $APP/api/orders >/dev/null

echo "== Ban DAY DU (actuator + micrometer-registry-prometheus) =="
for p in /actuator/prometheus /actuator/env /actuator/shutdown /actuator/heapdump; do
    printf "%-22s -> HTTP %s\n" "$p" "$(curl -s -o /dev/null -w '%{http_code}' $APP$p)"
done
echo "-- Noi dung /actuator/prometheus (dinh dang text cua Prometheus):"
curl -s $APP/actuator/prometheus | grep -E "^(# TYPE )?(ecommerce_orders_placed_total|jvm_memory_used_bytes\{.*heap.*G1 Eden|process_cpu_usage)" | head -5

echo
echo "== Ban THIEU micrometer-registry-prometheus =="
java -jar /tmp/nomicro/build/libs/ecommerce-api-0.0.1-SNAPSHOT.jar --server.port=8090 \
    --management.endpoints.web.exposure.include=health,prometheus,metrics >/tmp/nomicro.log 2>&1 &
pid=$!
for i in $(seq 40); do curl -s -o /dev/null localhost:8090/actuator/health && break; sleep 1; done
printf "%-22s -> HTTP %s\n" "/actuator/prometheus" "$(curl -s -o /dev/null -w '%{http_code}' localhost:8090/actuator/prometheus)"
echo "-- Chi co /actuator/metrics dang JSON (Prometheus khong doc duoc):"
curl -s "localhost:8090/actuator/metrics/process.cpu.usage" | cut -c1-140
kill $pid
