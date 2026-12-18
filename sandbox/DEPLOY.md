# Local sandbox configuration

See the [sandbox README](README.md) for build, start, and conformance commands.
Both stacks publish to loopback. The app port is for local seeding and direct
diagnostics. The proxy port serves Swagger and the user-facing API paths.

| Environment variable | Use |
| --- | --- |
| `SANDBOX_WEB_PORT` | Published proxy port. Defaults to 18181 for native and 18191 for BIAN. |
| `SANDBOX_APP_PORT` | Published app port. Defaults to 18182 for native and 18192 for BIAN. |
| `SANDBOX_PROJECT` | Docker Compose project name. Defaults to `cc-sandbox-native` or `cc-sandbox-bian`. |
| `SANDBOX_RUNTIME_DIR` | Host directory for generated nginx config, fixtures, and BIAN assets. Defaults to `sandbox/runtime/native` or `sandbox/runtime/bian`. Set a separate directory for each project. |
| `SANDBOX_PYTHON` | Python command. Defaults to `python3`. The BIAN scripts need the packages in `bian/requirements-conformance.txt`. |
| `SANDBOX_DB` | `h2` (default) or `postgres`. Use `reset` when switching databases. |
| `SANDBOX_DB_PASSWORD` and `SANDBOX_DB_USER` | PostgreSQL password and optional user (default `sandbox`). Set the password in your local environment. |
| `SANDBOX_FILL_UPSTREAM` | Optional fill gateway as `host:port` reachable from the proxy container. |
| `SANDBOX_TURNSTILE_SITE_KEY` | Optional public Turnstile site key for the fill button. |

Use the same project name, ports and runtime directory when starting, resetting
or stopping a stack. Docker Compose's generated runtime files, jars, and any
local environment settings belong outside version control. The native proxy
uses request and connection limits and serves a patched OpenAPI document.
It uses the empty real-IP include by default. The Cloudflare include is
available as a template for sites that use that proxy.

## Optional Fill gateway

Supply a separate gateway if you want **Fill with AI** in Swagger. It can fall
back to a deterministic request using the schema and the synthetic records.
Set the gateway's Turnstile verification secret and any LLM credentials through
its process environment. The sandbox proxy forwards Turnstile tokens supplied by
the browser.

| Stack | Gateway inputs relative to the proxy origin |
| --- | --- |
| Native | `/v3/api-docs`, `/fill-fixtures.json`, `/fill-hints.json` |
| BIAN | `/bian/fill-openapi-bian.json`, `/bian/seed-examples.json`, `/bian/fill-hints-bian.json` |

A reset regenerates the fixtures. BIAN Swagger also shows the resolved
synthetic requests in its examples panel without a gateway.
