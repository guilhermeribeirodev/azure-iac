FROM maven:3.9-eclipse-temurin-17 AS builder
WORKDIR /app
COPY pom.xml .
RUN mvn dependency:go-offline -q
COPY src ./src
RUN mvn package -DskipTests -q

FROM eclipse-temurin:17-jre-alpine
ARG TICKET="" BUILD_ID=""
WORKDIR /app
COPY --from=builder /app/target/*.jar app.jar
LABEL ticket=$TICKET build=$BUILD_ID
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
