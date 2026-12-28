FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /app
COPY pom.xml .
COPY .mvn .mvn
COPY mvnw mvnw
RUN chmod +x mvnw && ./mvnw dependency:go-offline -B
COPY src src
RUN ./mvnw package -DskipTests -B

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
RUN addgroup -S mealmatrix && adduser -S mealmatrix -G mealmatrix
COPY --from=build /app/target/mealmatrix-backend-1.0.0.jar app.jar
USER mealmatrix
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=25s \
  CMD wget -qO- http://127.0.0.1:${PORT:-8080}/api/health || exit 1
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
