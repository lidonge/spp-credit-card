# Public sandbox: deploy note

A try-it sandbox for the generated REST API of this platform: Swagger UI at `/swagger-ui.html`, OpenAPI at `/v3/api-docs`.
Data is synthetic and lost nightly. Nothing in the business `.spp` sources is changed.

## What is deployed

| Part | What | Memory |
| --- | --- | --- |
| App | the generated Spring Boot + MyBatis jar (`cardplatform-1.0.0.jar`, 34 MB, all 24 domains), in-memory H2, JDK 25 | about 650 MB resident after a full walk-through with `-Xmx768m` (limit the container to 1 GB) |
| Proxy | nginx 1.28: per-IP rate limit, global rate limit, request body limit, method allow-list, patched OpenAPI | about 11 MB |

Total: a 1 GB container for the app plus 128 MB for nginx. Cold start is 8 seconds, so the nightly restart is invisible.

## Build the jar

```bash
export JAVA_HOME=<JDK 25>  BASIC_CLI_JAR=<spp-basic-cli.jar>
scripts/sandbox-emit.sh /tmp/ccsandbox-out          # emits the Spring project; appends an APP `web { expose ...; }` block per domain in a STAGED copy
(cd /tmp/ccsandbox-out && mvn -q -DskipTests package)
cp /tmp/ccsandbox-out/target/cardplatform-1.0.0.jar sandbox/app.jar
```

The credit-card sources declare no `web` block in their `.app` files, so without the staged block the generated jar serves no REST paths.
`sandbox/exclude-scenarios.txt` lists scenarios to hide (empty by default).

## Run with Docker (recommended)

```bash
cd sandbox && docker compose up -d --build && ./reset.sh      # reset.sh seeds the books and writes runtime/openapi.json
```

* Public side: port 8091 (nginx). Put Cloudflare in front: proxied DNS record `sandbox.servpp.com` to the host, or a Cloudflare Tunnel to `http://localhost:8091`. Origin firewall: allow only Cloudflare ranges on 8091.
* `runtime/cloudflare-realip.conf` (copied from `cloudflare-realip.conf.cloudflare` by `reset.sh`) makes nginx rate-limit on `CF-Connecting-IP`. Behind a Tunnel, replace its content with `set_real_ip_from 127.0.0.1; real_ip_header CF-Connecting-IP;`. Refresh the ranges monthly from https://www.cloudflare.com/ips-v4 and `-v6`.
* In Cloudflare also add a rate-limiting rule (for example 30 requests per 10 seconds per IP on `sandbox.servpp.com`) and turn on Bot Fight Mode. nginx is the second line, Cloudflare the first.

## Nightly reset

```cron
0 3 * * *  /opt/ccsandbox/sandbox/reset.sh >> /var/log/ccsandbox-reset.log 2>&1
```

`reset.sh` restarts the app (a fresh in-memory H2), re-seeds the books and terms with `seed.sh`, and rewrites the patched OpenAPI.
The banner in the OpenAPI `info` says the data is reset daily around 03:00 UTC. Change both together.

## Without Docker (systemd)

```ini
# /etc/systemd/system/ccsandbox.service
[Service]
User=ccsandbox
Environment=JAVA_HOME=/opt/jdk-25
ExecStart=/opt/jdk-25/bin/java -Xms256m -Xmx768m -XX:+ExitOnOutOfMemoryError -jar /opt/ccsandbox/app.jar --server.port=8092 --server.address=127.0.0.1 --spring.config.additional-location=optional:file:/opt/ccsandbox/sandbox.properties
Restart=on-failure
MemoryMax=1G
NoNewPrivileges=true
ProtectSystem=strict
PrivateTmp=true
```

Install nginx from the distribution, use `nginx.conf` as `/etc/nginx/nginx.conf` with the files from `runtime/` in `/etc/nginx/sandbox/`, and run `systemctl restart ccsandbox` then `seed.sh` and `patch-openapi.py` from cron.
(`sandbox-ctl.sh reset` does stop, start, seed and patch in one step with a pid file; it is what the LAN staging run used.)

Tested: the LAN staging run used `sandbox-ctl.sh` for the app and the `nginx:1.28-alpine` container with `nginx.conf` (rate limit, body limit and method checks verified). `Dockerfile`, `docker-compose.yml` and `reset.sh` have not been executed yet; try them once on the target host before relying on them.

## Hardening in place

* Rate limit: 5 requests per second per IP (burst 20), 100 per second overall, 10 concurrent connections per IP, status 429.
* Request body limit 16 KB (413), header timeouts 10 s, upstream read timeout 15 s, Tomcat 32 threads.
* Only GET, POST, HEAD and OPTIONS pass (405 otherwise). `/actuator`, `/h2-console`, `/api/` and `/v3/api-docs.yaml` return 404. The generated API has no DELETE or PUT routes.
* No SQL console, no actuator, no file access; the H2 database is in memory and holds only synthetic rows. Spring `problemdetails` hides stack traces.
* OpenAPI `info` banner is added by `patch-openapi.py` at the proxy (the generated document is otherwise unchanged).

## Smoke test

`BASE=https://sandbox.servpp.com sandbox/journey.sh 1` walks open account, card, fee, authorisation, posting and statement. `sample` output: `journey-sample-output.txt`.
Test card numbers are generated from BIN 411111 (a published test range) and are Luhn-valid; holder names are fake.

## Operator checks

* `curl -s http://127.0.0.1:8092/v3/api-docs | jq '.paths | length'` must print 135 (138 operations).
* After every redeploy run the journey once; if the reset log shows `seed failed`, the sandbox is serving without its books.
