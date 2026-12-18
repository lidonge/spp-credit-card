FROM eclipse-temurin:25-jre
WORKDIR /app
ARG SANDBOX_JAR=app.jar
ARG SANDBOX_PROPERTIES=sandbox.properties
COPY ${SANDBOX_JAR} /app/app.jar
COPY ${SANDBOX_PROPERTIES} /app/sandbox.properties
USER 10001
ENV JAVA_TOOL_OPTIONS="-Xms128m -Xmx768m -XX:+ExitOnOutOfMemoryError"
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app/app.jar","--server.port=8080","--server.address=0.0.0.0","--spring.config.additional-location=file:/app/sandbox.properties"]
