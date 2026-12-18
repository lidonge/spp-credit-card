#!/usr/bin/env python3
"""Replay synthetic cases against a fresh BIAN sandbox and report OpenAPI results."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from datetime import datetime, timezone
import html
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

from openapi_core import Config, OpenAPI
from openapi_core.contrib.requests import RequestsOpenAPIRequest, RequestsOpenAPIResponse
from openapi_core.exceptions import OpenAPIError
import requests

from official_specs import BIAN_REVISION, DEFAULT_CACHE, atomic_write, cached_spec
from operation_catalog import HERE, load_catalog

GAP_NOTES = {
    "G1": "Several BIAN operations can share one scenario through separate APP blocks. "
          "When both path IDs bind to the same scenario field, both values must be equal.",
    "G4": "APP projection has no value transforms. The sandbox uses case-insensitive enum input, "
          "profile fields, and string amounts in minor units where documented.",
    "G5": "APP cannot project individual array elements. Operations whose reply is a list remain 501, "
          "and statement retrieval returns the header without lines.",
    "G6": "An unidentified participant can return HTTP 400 instead of 404. "
          "Business errors use application/problem+json.",
    "G8": "APP must bind each path ID. Some nested operations lack separate parent and child "
          "fields and remain 501.",
}
PATH_ID = re.compile(r"\{[A-Za-z0-9_]+\}")


def load_validators(catalog, cache, base, offline):
    def load_domain(name):
        spec, _ = cached_spec(name, catalog[name], cache, offline)
        # The local routing prefix is an APP deployment detail. Keep official paths,
        # parameters, bodies, statuses and media types for validation.
        spec["servers"] = [{"url": base}]
        return OpenAPI.from_dict(spec, config=Config(spec_validator_cls=None))

    domains = [name for name, rows in catalog.items() if any(op.implemented for op in rows.values())]
    with ThreadPoolExecutor(max_workers=8) as pool:
        return dict(zip(domains, pool.map(load_domain, domains)))


@contextmanager
def sandbox(args):
    with tempfile.TemporaryDirectory(prefix="bian-conformance-") as directory:
        work = Path(directory)
        log = work / "sandbox.log"
        with log.open("w", encoding="utf-8") as output:
            process = subprocess.Popen(
                [args.java, "-Xms128m", "-Xmx768m", f"-Djava.io.tmpdir={work}",
                 "-jar", str(args.jar.resolve()),
                 f"--spring.config.additional-location={args.properties.resolve().as_uri()}",
                 "--server.address=127.0.0.1", f"--server.port={args.port}",
                 "--spring.datasource.url=jdbc:h2:mem:bian_conformance;DB_CLOSE_DELAY=-1"],
                cwd=work, stdout=output, stderr=subprocess.STDOUT,
            )
            try:
                for _ in range(120):
                    if process.poll() is not None:
                        break
                    logs = log.read_text(errors="replace")
                    started = re.search(r"Tomcat started on port (\d+)", logs)
                    if started and "Started Application in " in logs:
                        base = f"http://127.0.0.1:{started[1]}"
                        print(f"Sandbox ready on {base}", flush=True)
                        yield base, work
                        return
                    time.sleep(0.5)
                raise RuntimeError("Sandbox startup failed\n" + "\n".join(log.read_text(errors="replace").splitlines()[-12:]))
            finally:
                if process.poll() is None:
                    process.terminate()
                    try:
                        process.wait(timeout=10)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()


def seed_examples(base, work):
    output = work / "seed-examples.json"
    port = base.rsplit(":", 1)[1]
    seed = subprocess.run(
        [sys.executable, str(HERE / "seed-bian.py"), "--port", port, "--output", str(output)],
        capture_output=True, text=True, timeout=120,
    )
    if seed.returncode:
        detail = (seed.stderr or seed.stdout).splitlines()[-1:]
        raise RuntimeError(f"Sandbox seed failed: {' '.join(detail)}")
    return json.loads(output.read_text(encoding="utf-8"))


def fixture_index(catalog, steps):
    implemented = {
        (op.method, op.path): (name, op)
        for name, rows in catalog.items() for op in rows.values() if op.implemented
    }
    indexed = {}
    for step in steps:
        key = step["method"], step["template"]
        if key not in implemented:
            raise ValueError(f"Example references an operation outside the implemented catalog: {key}")
        if key in indexed:
            raise ValueError(f"Duplicate example for {key}")
        indexed[key] = implemented[key]
    return indexed, implemented.keys() - indexed.keys()


def schema_error(validator, *args):
    try:
        validator(*args)
    except OpenAPIError as error:
        # openapi-core chains the field-level JSON schema error under a body/parameter error.
        messages = []
        while error is not None:
            messages.append(str(error).split("\n\n", 1)[0])
            error = error.__cause__
        return " / ".join(messages)[:600]
    return None


def replay(session, base, validators, steps, index, results):
    for step in steps:
        method, template = step["method"], step["template"]
        domain, op = index[method, template]
        path = step["path"]
        if not re.fullmatch(PATH_ID.sub("[^/]+", op.path), path):
            raise ValueError(f"{method} {path} does not match fixture operation {op.path}")
        request = session.prepare_request(
            requests.Request(method, base + path, json=step.get("body"), params=step.get("query"),
                             headers={"Accept": "application/json"})
        )
        validator = validators[domain]
        api_request = RequestsOpenAPIRequest(request)
        request_error = schema_error(validator.validate_request, api_request)
        result = {"status": None, "request": request_error is None, "response": None, "issues": []}
        if request_error:
            result["issues"].append(f"Request: {request_error}")

        wire_request = request.copy()
        wire_request.url = f"{base}/{op.domain}{request.path_url}"
        try:
            response = session.send(wire_request, timeout=10, allow_redirects=False)
            result["status"] = response.status_code
            response_error = schema_error(validator.validate_response, api_request, RequestsOpenAPIResponse(response))
            result["response"] = response_error is None
            if response_error:
                result["issues"].append(f"Response: {response_error}")
            if not 200 <= response.status_code < 300:
                try:
                    code = response.json().get("code")
                except (ValueError, AttributeError):
                    code = None
                result["issues"].append(f"HTTP {response.status_code}" + (f" ({code})" if code else ""))
        except requests.RequestException as error:
            result["issues"].append(type(error).__name__)

        result["pass"] = not result["issues"]
        results.setdefault(op, []).append(result)
        outcome = "PASS" if result["pass"] else "FAIL"
        detail = "; ".join(result["issues"])
        print(f"{outcome} {domain}.{op.operation_id} {method} {request.path_url} HTTP {result['status']} "
              f"request={result['request']} response={result['response']} {detail}", flush=True)


def counts(operations, results):
    live = [op for op in operations if op.implemented]
    passed = sum(bool(results.get(op)) and all(call["pass"] for call in results[op]) for op in live)
    return {"implemented": len(live), "pass": passed, "fail": len(live) - passed,
            "not_implemented": len(operations) - len(live)}


def report(summary, catalog, results):
    def text(value):
        return html.escape(str(value))

    def row(*columns):
        return "<tr>" + "".join(f"<td>{text(column)}</td>" for column in columns) + "</tr>\n"

    domains = "".join(row(name, c["implemented"], c["pass"], c["fail"], c["not_implemented"])
                      for name, c in summary["service_domains"].items())
    operations = []
    for name, entries in catalog.items():
        for op in entries.values():
            calls = results.get(op, [])
            if not op.implemented:
                operations.append(row(name, op.operation_id, f"{op.method} {op.path}", "501 (catalog)",
                                      "—", "—", op.reason))
                continue
            for call in calls or [{"status": "—", "request": None, "response": None,
                                   "issues": ["No result"], "pass": False}]:
                checks = {True: "Pass", False: "Fail", None: "—"}
                status = f"{call['status'] or '—'} {'Pass' if call['pass'] else 'Fail'}"
                issues = [*call["issues"], op.note]
                operations.append(row(name, op.operation_id, f"{op.method} {op.path}", status,
                                      checks[call["request"]], checks[call["response"]],
                                      "; ".join(filter(None, issues))))
    notes = "".join(f"<li><strong>{gap}</strong> {text(note)}</li>" for gap, note in GAP_NOTES.items())
    errors = "".join(f"<li>{text(error)}</li>" for error in summary["run_errors"])
    return f"""<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>BIAN 14.0 sandbox conformance report</title>
<style>
body {{ font: 1rem/1.5 system-ui, sans-serif; max-width: 90rem; margin: auto; padding: 1.5rem; color: #172637 }}
table {{ width: 100%; border-collapse: collapse }}
th, td {{ padding: .55rem; border-bottom: 1px solid #d8e0e8; vertical-align: top; text-align: left; overflow-wrap: anywhere }}
th {{ background: #edf3fa }}
.scroll {{ overflow-x: auto }}
</style>
<main>
<h1>BIAN 14.0 sandbox conformance report</h1>
<p>This project maintains its own mapping to BIAN Service Landscape 14.0. BIAN is a trademark of its owner.</p>
<p>Run {text(summary["finished_at"])} (UTC) · <a href="https://github.com/bian-official/public/tree/{BIAN_REVISION}">Pinned BIAN OpenAPI revision</a> · <a href="operations.csv">Operation catalog</a></p>
<p>{summary["pass"]} of {summary["implemented"]} implemented operations passed. Passing requires a 2xx response
and successful OpenAPI request and response validation for every fixture for that operation.
The 501 column counts unimplemented routes from the catalog.</p>
{f"<h2>Run errors</h2><ul>{errors}</ul>" if errors else ""}
<h2>Service domains</h2>
<div class="scroll"><table><thead><tr><th>Service domain</th><th>Implemented</th><th>Passing</th><th>Failing</th><th>501</th></tr></thead>
<tbody>{domains}</tbody></table></div>
<h2>Known deviations</h2>
<ul>{notes}</ul>
<h2>Operation results and catalog notes</h2>
<div class="scroll"><table><thead><tr><th>Service domain</th><th>Operation</th><th>Route</th><th>HTTP / result</th><th>Request</th><th>Response</th><th>Deviations and notes</th></tr></thead>
<tbody>{''.join(operations)}</tbody></table></div>
</main>
</html>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--java", default="java")
    parser.add_argument("--jar", type=Path, default=HERE / "app-bian.jar")
    parser.add_argument("--properties", type=Path, default=HERE / "sandbox.properties")
    parser.add_argument("--port", type=int, default=0, help="loopback port, or 0 for an ephemeral port")
    parser.add_argument("--cache", type=Path, default=DEFAULT_CACHE)
    parser.add_argument("--offline", action="store_true", help="require cached contracts and use only the loopback jar")
    parser.add_argument("--report", type=Path, default=HERE / "dist/conformance.html")
    parser.add_argument("--summary", type=Path, default=HERE / "dist/conformance.json")
    args = parser.parse_args()

    catalog = {}
    results = {}
    run_errors = []
    try:
        catalog = load_catalog()
        with requests.Session() as session:
            session.trust_env = False
            with sandbox(args) as (base, work):
                steps = seed_examples(base, work)
                index, missing = fixture_index(catalog, steps)
                run_errors.extend(f"Missing fixture for {method} {path}" for method, path in sorted(missing))
                validators = load_validators(catalog, args.cache, base, args.offline)
                replay(session, base, validators, steps, index, results)
    except (OSError, RuntimeError, ValueError, OpenAPIError, subprocess.SubprocessError) as error:
        run_errors.append(str(error))
        for message in run_errors:
            print(message, flush=True)

    summary = {
        "bian_revision": BIAN_REVISION,
        "finished_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        **counts([op for rows in catalog.values() for op in rows.values()], results),
        "http_calls": sum(len(calls) for calls in results.values()),
        "run_errors": run_errors,
        "service_domains": {name: counts(list(rows.values()), results) for name, rows in catalog.items()},
    }
    summary["ok"] = bool(summary["implemented"]) and not (summary["fail"] or run_errors)
    atomic_write(args.report, report(summary, catalog, results))
    atomic_write(args.summary, json.dumps(summary, indent=2) + "\n")
    print(f"{summary['pass']} passed, {summary['fail']} failed, "
          f"{summary['not_implemented']} catalog 501, {len(run_errors)} run errors")
    return 0 if summary["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
