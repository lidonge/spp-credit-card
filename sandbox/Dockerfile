# Sandbox app image. Build context = this directory plus the emitted jar:
#   scripts/sandbox-emit.sh /tmp/out && (cd /tmp/out && mvn -q -DskipTests package) && cp /tmp/out/target/cardplatform-1.0.0.jar sandbox/app.jar
FROM eclipse-temurin:25-jre
WORKDIR /app
COPY app.jar /app/app.jar
COPY sandbox.properties /app/sandbox.properties
USER 10001
ENV JAVA_TOOL_OPTIONS="-Xms256m -Xmx768m -XX:+ExitOnOutOfMemoryError"
EXPOSE 8092
ENTRYPOINT ["java","-jar","/app/app.jar","--server.port=8092","--server.address=0.0.0.0","--spring.config.additional-location=optional:file:/app/sandbox.properties"]
