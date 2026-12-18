# Local credit card sandboxes

The native sandbox exposes the generated S++ REST API. The BIAN sandbox
implements BIAN 14.0 semantic API shapes for 221 operations. Coverage is published in the
[operation catalog](bian/operations.csv) and the local
conformance report. Keep public BIAN claims to that wording. Use synthetic data
in both sandboxes.

## Build and run

Run from the repository root with JDK 25, Maven, Docker Compose, curl, and Bash
with GNU date (`gdate` from coreutils on macOS). Set `BASIC_CLI_JAR` to the
Basic CLI built from SDK revision `dd9a4b26fe480bf15f489076602c904c2258707f`
and install the matching Maven artifacts. Maven honors `MAVEN_OPTS`.

```sh
python3 -m venv sandbox/.venv
sandbox/.venv/bin/pip install -r sandbox/bian/requirements-conformance.txt
export SANDBOX_PYTHON="$PWD/sandbox/.venv/bin/python"

scripts/sandbox-emit.sh sandbox/build/native
scripts/sandbox-emit.sh --bian sandbox/build/bian
cp sandbox/build/native/app.jar sandbox/app.jar
cp sandbox/build/bian/app-bian.jar sandbox/bian/app-bian.jar

sandbox/sandbox-ctl.sh native start
sandbox/sandbox-ctl.sh bian start
```

Open the native Swagger UI at `http://127.0.0.1:18181/swagger-ui.html` and the
BIAN UI at `http://127.0.0.1:18191/bian/`. Each stack has its own loopback ports
and disposable in-memory H2 by default. For PostgreSQL, supply a local
`SANDBOX_DB_PASSWORD` in the environment and start the stack with
`SANDBOX_DB=postgres`. The stack seeds its own temporary PostgreSQL container.

```sh
BASE=http://127.0.0.1:18181 sandbox/journey.sh 1
BASE=http://127.0.0.1:18181 sandbox/negative.sh
curl -fsS http://127.0.0.1:18191/bian/CreditCard/DEMO1/Retrieve
```

Use `sandbox/sandbox-ctl.sh native reset` or `bian reset` to discard the
selected stack's database and reseed it. Use `native stop` or `bian stop` to
remove that stack and its disposable database. See [local configuration](DEPLOY.md)
for port overrides and the optional Fill gateway.

## BIAN conformance

A BIAN start downloads the pinned raw contracts and Swagger assets. Run the
offline check after the cache is populated. The runner starts its own BIAN jar
with fresh H2 on an ephemeral loopback port, replays synthetic fixtures, and
validates requests and 2xx responses against the original BIAN contracts.

```sh
"$SANDBOX_PYTHON" sandbox/bian/conformance.py --offline \
  --cache sandbox/runtime/bian/spec-cache \
  --report sandbox/runtime/bian/dist/conformance.html \
  --summary sandbox/runtime/bian/dist/conformance.json
```

The expected result is 221 passing operations. The catalog marks 187 other
operations HTTP 501. See [BIAN API coverage and deviations](../docs/bian-api.md).
