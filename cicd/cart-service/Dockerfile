# Stage 1: Build ma nguon
FROM eclipse-temurin:17-jdk-alpine AS builder
WORKDIR /app
COPY . .
RUN ./gradlew bootJar

# Stage 2: Runtime
# [___] 1: chi can JRE de chay JAR, khong can JDK/Gradle/ma nguon -> image nho va it lo hong hon
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
# [___] 2: chi lay file JAR da build tu stage builder sang stage runtime
COPY --from=builder /app/build/libs/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
