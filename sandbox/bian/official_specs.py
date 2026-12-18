"""Fetch and identify the pinned BIAN 14.0 OpenAPI contracts."""

from pathlib import Path
import tempfile
import time
from http.client import HTTPException
from urllib.error import HTTPError
from urllib.parse import quote
from urllib.request import urlopen

import yaml

from operation_catalog import METHODS

BIAN_REVISION = "b58bf4c2c300dd018afc084e9bb24b7adaaa3500"
BIAN_RAW = f"https://raw.githubusercontent.com/bian-official/public/{BIAN_REVISION}"
BIAN_OAS = "release14.0.0/semantic-apis/oas3 /yamls"
DEFAULT_CACHE = Path(__file__).resolve().parent / ".cache"


def fetch(url):
    for attempt in range(3):
        try:
            with urlopen(url, timeout=20) as response:
                return response.read()
        except (OSError, HTTPException) as error:
            if attempt == 2 or (isinstance(error, HTTPError) and error.code not in {429, 500, 502, 503, 504}):
                raise RuntimeError(f"Could not download {url}: {error}") from error
            time.sleep(attempt + 1)


def atomic_write(path, contents):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as output:
        temp = Path(output.name)
        try:
            output.write(contents)
            output.close()
            temp.chmod(0o644)
            temp.replace(path)
        finally:
            temp.unlink(missing_ok=True)


def cached_spec(name, expected, cache, offline=False):
    path = cache / BIAN_REVISION / f"{name}.yaml"
    try:
        return load_spec(name, path.read_bytes(), expected)
    except FileNotFoundError:
        if offline:
            raise ValueError(f"Missing cached BIAN contract {path}; prepare the cache with build-specs.py.") from None
    source = fetch(f"{BIAN_RAW}/{quote(BIAN_OAS)}/{name}.yaml")
    result = load_spec(name, source, expected)
    atomic_write(path, source.decode("utf-8"))
    return result


def load_spec(name, source, expected):
    try:
        spec = yaml.load(source, Loader=getattr(yaml, "CSafeLoader", yaml.SafeLoader))
        version = spec["openapi"], spec["info"]["version"]
    except (KeyError, TypeError, yaml.YAMLError) as error:
        raise ValueError(f"{name}: could not read the pinned OpenAPI document") from error
    if version != ("3.0.1", "14.0.0"):
        raise ValueError(f"{name}: expected BIAN 14.0.0 OpenAPI 3.0.1")
    operations = {
        (path, method): operation
        for path, item in spec["paths"].items()
        for method, operation in item.items() if method in METHODS
    }
    if operations.keys() != expected.keys():
        raise ValueError(
            f"{name}: CSV differs from upstream. Missing from CSV: "
            f"{operations.keys() - expected.keys()}. Missing upstream: {expected.keys() - operations.keys()}"
        )
    for key, operation in operations.items():
        entry = expected[key]
        if entry.operation_id != operation.get("operationId"):
            raise ValueError(f"{name}: operationId differs for {entry.method} {entry.path}")
    return spec, operations
