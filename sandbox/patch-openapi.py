#!/usr/bin/env python3
"""Fetch the generated OpenAPI document from the app and write a copy whose `info` carries the sandbox banner.
The generator output is otherwise unchanged. Usage: patch-openapi.py <app base url> <output file>"""
import json, sys, urllib.request

DESCRIPTION = """**Native S++ REST sandbox. Synthetic data only.**

Use test card numbers and synthetic records. A reset discards local sandbox data and reloads the demo fixtures. Rate and request size limits apply at the proxy.

This API exposes the generated S++ paths and schemas. The separate BIAN facade and its operation catalog are described in docs/bian-api.md.

Amounts are integers in minor units. The sandbox/journey.sh walkthrough opens an account, issues and activates a card, authorizes and posts a purchase, and closes the billing cycle."""

base, out = sys.argv[1].rstrip("/"), sys.argv[2]
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
with opener.open(base + "/v3/api-docs", timeout=10) as response:
    doc = json.load(response)
doc["info"] = {
    "title": "S++ Open Credit Card Platform: public sandbox (native S++ REST API)",
    "version": "sandbox",
    "description": DESCRIPTION,
    "license": {"name": "Apache-2.0", "url": "https://www.apache.org/licenses/LICENSE-2.0"},
}
doc["servers"] = [{"url": "/", "description": "This sandbox"}]
json.dump(doc, open(out, "w"), indent=1)
print(out, len(doc["paths"]), "paths")
