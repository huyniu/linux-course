# Image runtime cho hr-service: chi dung file JAR da build o stage "build" (lay tu artifacts)
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY build/libs/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
