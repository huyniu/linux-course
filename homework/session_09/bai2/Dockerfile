# 1. Chon base image chua JRE 17 gon nhe
FROM eclipse-temurin:17-jre-alpine

# 2. Tao thu muc lam viec trong container
WORKDIR /app

# 3. Copy file jar tu thu muc build cua Gradle vao container
COPY build/libs/payment-service-1.0.0.jar app.jar

# 4. Mo port 8080 de giao tiep voi cac microservices khac
EXPOSE 8080

# 5. Lenh khoi chay ung dung Spring Boot
ENTRYPOINT ["java", "-jar", "app.jar"]
