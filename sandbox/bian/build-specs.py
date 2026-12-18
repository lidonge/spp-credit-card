#!/usr/bin/env python3
"""Build the static BIAN 14.0 OpenAPI and Swagger UI distribution."""

import argparse
import base64
import hashlib
from html import escape
import io
import json
import os
import tarfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import yaml

from official_specs import BIAN_RAW, DEFAULT_CACHE, cached_spec, fetch
from operation_catalog import HERE, load_bindings, load_catalog, route_keys

SWAGGER_VERSION = "5.31.0"
SWAGGER_SHA512 = "zSUTIck02fSga6rc0RZP3b7J7wgHXwLea8ZjgLA3Vgnb8QeOl3Wou2/j5QkzSGeoz6HusP/coYuJl33aQxQZpg=="
AJV_VERSION = "8.17.1"
AJV_SHA512 = "KzJwANMzTTR/RERGnkx+bHzmxIfMTPMMv7+cH1d6Lx9UQ7BZyhiieq4hnO5lRuBWOtYTUL8hyWs7RJYI/45Rtg=="
AJV_LICENSE_SHA256 = "a05350a88e318e4f5f2c2a1ff1e2e88daa4dd38e6e78b71cccae422bdc762cc3"
MAPPING_NOTE = (
    "This project maintains its own mapping to BIAN Service Landscape 14.0. "
    "BIAN is a trademark of its owner."
)


def build_spec(name, expected, bindings, routes, cache):
    spec, operations = cached_spec(name, expected, cache)
    spec["servers"] = [{"url": "/bian"}]
    info = spec["info"]
    info["description"] = f"{info.get('description', '').rstrip()}\n\n{MAPPING_NOTE}".strip()
    for key, operation in operations.items():
        entry = expected[key]
        operation["x-spp-class"] = entry.classification
        operation["x-spp-scenario"] = routes.get((entry.method, entry.path), entry.scenario)
        operation["x-spp-status"] = entry.status
        summary = operation.get("summary", entry.operation_id)
        if entry.implemented:
            operation["summary"] = f"[S++: {entry.scenario}] {summary}"
            _, fields = bindings[entry.method, entry.path]
            for source in fields:
                if source.startswith("query."):
                    add_query_parameter(spec, operation, source.split(".", 1)[1])
        else:
            operation["summary"] = f"[Not implemented: {entry.reason}] {summary}"
            operation["responses"]["501"] = {
                "description": entry.error_message,
                "content": {"application/json": {"schema": {"$ref": "#/components/schemas/HTTPError"}}},
            }
    header = "# Modified from bian-official/public under Apache-2.0. See NOTICE.\n"
    return (header + yaml.safe_dump(spec, allow_unicode=True, sort_keys=False)).encode()


def add_query_parameter(spec, operation, name):
    parameters = operation.setdefault("parameters", [])
    for parameter in parameters:
        if "$ref" in parameter:
            parameter = spec["components"]["parameters"][parameter["$ref"].rsplit("/", 1)[1]]
        if parameter.get("in") == "query" and parameter.get("name") == name:
            return
    parameters.append({"in": "query", "name": name, "schema": {"type": "string"},
                       "description": "Sandbox adapter query parameter."})


def checked_archive(package, version, sha512):
    url = f"https://registry.npmjs.org/{package}/-/{package}-{version}.tgz"
    archive = fetch(url)
    if base64.b64encode(hashlib.sha512(archive).digest()).decode() != sha512:
        raise ValueError(f"{package} archive checksum mismatch")
    return tarfile.open(fileobj=io.BytesIO(archive), mode="r:gz")


def swagger_assets():
    with checked_archive("swagger-ui-dist", SWAGGER_VERSION, SWAGGER_SHA512) as tar:
        assets = {
            name: tar.extractfile(f"package/{name}").read()
            for name in ("swagger-ui.css", "swagger-ui-bundle.js", "swagger-ui-standalone-preset.js")
        }
        assets["SWAGGER-UI-LICENSE"] = tar.extractfile("package/LICENSE").read()
        assets["SWAGGER-UI-NOTICE"] = tar.extractfile("package/NOTICE").read()
    return assets


def ajv_assets():
    license_text = fetch(f"https://raw.githubusercontent.com/ajv-validator/ajv/v{AJV_VERSION}/LICENSE")
    if hashlib.sha256(license_text).hexdigest() != AJV_LICENSE_SHA256:
        raise ValueError("Ajv license checksum mismatch")
    with checked_archive("ajv-dist", AJV_VERSION, AJV_SHA512) as tar:
        return {"ajv7.min.js": tar.extractfile("package/dist/ajv7.min.js").read(),
                "AJV-LICENSE": license_text}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=HERE / "dist", help="static output directory")
    parser.add_argument("--cache", type=Path, default=DEFAULT_CACHE, help="cache of raw pinned BIAN contracts")
    args = parser.parse_args()
    site_key = os.environ.get("SANDBOX_TURNSTILE_SITE_KEY", "")
    catalog = load_catalog()
    bindings = load_bindings()
    routes = route_keys()
    with ThreadPoolExecutor(max_workers=8) as pool:
        specs = {name: pool.submit(build_spec, name, rows, bindings, routes, args.cache) for name, rows in catalog.items()}
        license_file = pool.submit(fetch, f"{BIAN_RAW}/LICENSE")
        swagger = pool.submit(swagger_assets)
        ajv = pool.submit(ajv_assets)
        files = {f"specs/{name}.yaml": future.result() for name, future in specs.items()}
        files["LICENSE"] = license_file.result()
        files.update(swagger.result())
        files.update(ajv.result())

    urls = [{"name": name, "url": f"specs/{name}.yaml"} for name in catalog]
    config = {
        "urls": urls,
        "urls.primaryName": "PartyReferenceDataDirectory",
        "dom_id": "#swagger-ui",
        "docExpansion": "none",
        "layout": "StandaloneLayout",
        "validatorUrl": None,
    }
    serialized = json.dumps(config, indent=2)
    files["swagger-initializer.js"] = (
        "window.ui = SwaggerUIBundle({\n"
        f"  ...{serialized},\n"
        "  presets: [SwaggerUIBundle.presets.apis, SwaggerUIStandalonePreset],\n"
        "  plugins: [window.BianSchema.plugin]\n"
        "});\n"
    ).encode()
    for name in ("seed-examples.js", "operations.csv", "NOTICE", "response-validation.js", "swagger-plugins.css"):
        files[name] = (HERE / name).read_bytes()
    html = (HERE / "index.html").read_text(encoding="utf-8")
    files["index.html"] = html.replace(
        'data-turnstile-sitekey=""',
        f'data-turnstile-sitekey="{escape(site_key, quote=True)}"',
    ).encode()
    files["fill-plugin.js"] = (HERE.parent / "fill-plugin.js").read_bytes()
    for name, contents in files.items():
        path = args.out / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(contents)
    print(f"Built {len(catalog)} BIAN 14.0 specs with {sum(map(len, catalog.values()))} operations")


if __name__ == "__main__":
    main()
