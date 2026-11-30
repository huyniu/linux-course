# Stage 1: build file JAR
FROM eclipse-temurin:21-jdk-alpine AS builder
WORKDIR /app
COPY . .
RUN chmod +x gradlew && ./gradlew bootJar -x test --no-daemon

# Stage 2: runtime chi co JRE
FROM eclipse-temurin:21-jre-alpine
# Lien ket package tren GHCR voi repo nay, de workflow trong repo doc duoc image bang GITHUB_TOKEN
LABEL org.opencontainers.image.source=https://github.com/huyniu/linux-course
LABEL org.opencontainers.image.description="QuickBite payment-service"
WORKDIR /app
COPY --from=builder /app/build/libs/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
