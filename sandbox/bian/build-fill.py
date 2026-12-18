#!/usr/bin/env python3
"""Build chat-fill's BIAN schema and hints from the seeded sandbox examples."""

import argparse
import json
from pathlib import Path
from tempfile import NamedTemporaryFile

import yaml

from operation_catalog import HERE, load_bindings, load_catalog, route_keys

JSON_TYPE = {str: "string", int: "integer", float: "number", bool: "boolean"}
# The model can vary synthetic contact text. Seed keys, dates, amounts and
# business flags stay fixed so the example still exercises the intended record.
EDITABLE = {("party.registerParty", "PartyReference.PartyName.Name"),
            ("party.changePartyContact", "PartyReference.PartyName.Name")}
FRESH = {("party.registerParty", "PartyReference.PartyIdentification.PartyIdentification.IdentifierValue"): "@fresh:PARTY-"}


def dereference(spec, schema):
    while "$ref" in schema:
        _, _, section, key = schema["$ref"].split("/", 3)
        schema = spec["components"][section][key]
    return schema


def leaves(body, prefix=""):
    for name, value in body.items():
        path = prefix + name
        if isinstance(value, dict):
            yield from leaves(value, path + ".")
        else:
            yield path, value


def body_schema(spec, operation, scenario, mappings, candidate):
    request = dereference(spec, operation.get("requestBody", {}))
    media = request.get("content", {}).get("application/json")
    if media is None:
        if candidate:
            raise ValueError(f"{scenario}: seed body supplied for an operation without a JSON request")
        return None, {}, []
    wire_schema = media["schema"]
    properties, template, locked = {}, {}, []
    for path, value in leaves(candidate or {}):
        field = mappings.get("body." + path)
        if field is None:
            continue
        item = wire_schema
        for segment in path.split("."):
            item = dereference(spec, item).get("properties", {}).get(segment, {})
        item = dereference(spec, item)
        if item.get("type") == "string" and type(value) in (int, float, bool):
            value = json.dumps(value)
        # The gateway sees only fields the seed sends through the APP projection.
        # The browser checks its answer against the full upstream request schema.
        desc = item.get("description") or field
        shape = {"type": JSON_TYPE[type(value)], "description": desc}
        if shape["type"] == "string":
            if item.get("enum") and value in item["enum"]:
                shape["enum"] = item["enum"]
            if item.get("format") in {"date", "date-time"}:
                shape["format"] = item["format"]
        parents = path.split(".")
        leaf = parents.pop()
        schema_parent, template_parent = properties, template
        for parent in parents:
            node = schema_parent.setdefault(parent, {"type": "object", "properties": {}})
            schema_parent = node["properties"]
            template_parent = template_parent.setdefault(parent, {})
        schema_parent[leaf] = shape
        template_parent[leaf] = FRESH.get((scenario, path), value)
        if (scenario, path) not in EDITABLE:
            locked.append(path)
    return {"type": "object", "properties": properties}, template, locked


def parameters(template, seed, mappings):
    names = {}
    for segment, example in zip(template.split("/"), seed["path"].split("/"), strict=True):
        if segment.startswith("{") and segment.endswith("}") and example:
            names[segment[1:-1]] = example
        elif segment != example:
            raise ValueError(f"Seed path {seed['path']} does not match {template}")
    names.update({k: str(v) for k, v in seed.get("query", {}).items() if f"query.{k}" in mappings})
    # chat-fill accepts parameter examples through its pathParams interface.
    # Swagger applies each by its location from the public operation definition.
    args = [
        {"in": "path", "name": name, "required": True, "schema": {"type": "string"}}
        for name in names
    ]
    return args, names


def build(dist, examples):
    catalog = {(op.method, op.path): (name, op) for name, rows in load_catalog().items()
               for op in rows.values() if op.implemented}
    bindings = load_bindings()
    keys = route_keys()
    specs, paths, hints = {}, {}, {}
    seen = set()
    for seed in examples:
        method, path = seed["method"], seed["template"]
        key = method, path
        if key not in catalog:
            raise ValueError(f"Seed example is outside the implemented catalog: {method} {path}")
        name, entry = catalog[key]
        scenario, mappings = bindings.get(key, (None, {}))
        route = keys.get(key)
        if (key in seen or seed["operationId"] != entry.operation_id
                or scenario != entry.scenario or route in hints):
            raise ValueError(f"Conflicting seed example for {method} {path}")
        seen.add(key)
        if name not in specs:
            specs[name] = yaml.safe_load((dist / "specs" / (name + ".yaml")).read_text(encoding="utf-8"))
        spec = specs[name]
        official = spec["paths"][path][method.lower()]
        schema, body, lock = body_schema(spec, official, route, mappings, seed.get("body"))
        args, values = parameters(path, seed, mappings)
        op = {"operationId": route, "summary": official["summary"], "parameters": args}
        if schema is not None:
            op["requestBody"] = {"content": {"application/json": {"schema": schema}}}
        paths.setdefault(path, {})[method.lower()] = op
        hints[route] = {"template": body, "path": values, "lock": lock, "new": []}
    if missing := catalog.keys() - seen:
        routes = ", ".join(f"{method} {path}" for method, path in sorted(missing))
        raise ValueError(f"Missing seed examples for implemented BIAN operations: {routes}")
    return {"openapi": "3.0.1", "paths": paths}, hints


def publish(path, value):
    with NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as stream:
        temp = Path(stream.name)
        try:
            json.dump(value, stream, indent=2)
            stream.write("\n")
            stream.close()
            temp.chmod(0o644)
            temp.replace(path)
        finally:
            temp.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dist", type=Path, default=HERE / "dist")
    parser.add_argument("--seed-examples", type=Path, default=HERE / "seed-examples.json",
                        help="Resolved JSON published by the BIAN seed script after a reset")
    args = parser.parse_args()
    examples = json.loads(args.seed_examples.read_text(encoding="utf-8"))
    doc, hints = build(args.dist, examples)
    publish(args.dist / "fill-openapi-bian.json", doc)
    publish(args.dist / "fill-hints-bian.json", hints)
    print(f"Built chat-fill hints for {len(hints)} seeded BIAN operations")


if __name__ == "__main__":
    main()
