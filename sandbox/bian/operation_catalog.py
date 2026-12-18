"""Read the operation coverage and routing catalog shared by the sandbox tools."""

import csv
import re
from collections import defaultdict
from dataclasses import dataclass
from pathlib import Path

HERE = Path(__file__).resolve().parent
METHODS = frozenset({"get", "put", "post", "delete", "options", "head", "patch", "trace"})
CLASSES = frozenset({"direct", "payload-mapping", "new-behaviour", "out-of-scope"})
# The official spec has zero operations, so it has no rows in operations.csv.
EMPTY_SERVICE_DOMAINS = ("CardTransactionTracking",)
SEGMENT = r"(?:[A-Za-z0-9_-]+|\{[A-Za-z0-9_]+\})"
SCENARIO = r"[a-z][a-z0-9_]*\.[A-Za-z_][A-Za-z0-9_]*"

BINDING = re.compile(
    r'@parameter\(path="([^"]+)",\s*method="([A-Z]+)"[^)]*\)\s*'
    r'@payload\(request\s*=\s*"([^"]*)",.*?\)\s*\{\s*(\w+)\s*;\s*\}',
    re.DOTALL,
)


@dataclass(frozen=True)
class Operation:
    method: str
    path: str
    operation_id: str
    classification: str
    scenario: str
    note: str
    status: str

    @property
    def implemented(self):
        return self.status == "implemented"

    @property
    def domain(self):
        return self.scenario.split(".", 1)[0]

    @property
    def reason(self):
        return self.note or "APP interface binding pending"

    @property
    def error_message(self):
        return f"{self.classification}: {self.reason}; see /bian/ for operation coverage"


def load_catalog():
    domains = defaultdict(dict, {name: {} for name in EMPTY_SERVICE_DOMAINS})
    with (HERE / "operations.csv").open(encoding="utf-8", newline="") as source:
        for row in csv.DictReader(source):
            name = row["service_domain"]
            operation = Operation(
                row["method"], row["bian_path"], row["operationId"], row["class"],
                row["spp_scenario"], row["note"], row["status"],
            )
            if (not re.fullmatch(r"[A-Za-z][A-Za-z0-9]+", name)
                    or not re.fullmatch(rf"/{name}(?:/{SEGMENT})+", operation.path)
                    or operation.method.lower() not in METHODS
                    or operation.method != operation.method.upper()
                    or operation.classification not in CLASSES
                    or operation.status not in {"implemented", "not-implemented"}):
                raise ValueError(f"Invalid operation: {name} {operation}")
            if operation.implemented and (
                    operation.classification not in {"direct", "payload-mapping"}
                    or not re.fullmatch(SCENARIO, operation.scenario)):
                raise ValueError(f"Invalid implemented operation: {operation}")
            key = (operation.path, operation.method.lower())
            if key in domains[name]:
                raise ValueError(f"Duplicate operation: {operation.method} {operation.path}")
            domains[name][key] = operation
    return dict(sorted(domains.items()))


def route_keys():
    """Unique key per APP binding: the scenario for its first block, <scenario>_2, _3 ... for further blocks (G1)."""
    counts, keys = defaultdict(int), {}
    for key, (scenario, _) in load_bindings().items():
        counts[scenario] += 1
        keys[key] = scenario if counts[scenario] == 1 else f"{scenario}_{counts[scenario]}"
    return keys


def load_bindings():
    bindings = {}
    for file in sorted((HERE / "fragments").glob("*.bian.app")):
        domain = file.name.split(".")[0]
        for path, method, request, scenario in BINDING.findall(file.read_text(encoding="utf-8")):
            key = method, "/" + path
            if key in bindings:
                raise ValueError(f"Duplicate APP binding: {key}")
            fields = {}
            for assignment in request.split(","):
                if assignment.strip():
                    target, source = map(str.strip, assignment.split("=", 1))
                    fields[source] = target
            bindings[key] = (f"{domain}.{scenario}", fields)
    return bindings
