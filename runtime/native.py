#!/usr/bin/env python3
"""Native Workspace API using the current agent's rotating runtime identity.

Only public API coordinates/CA are mounted with this helper. The platform owns
and rotates EGREGON_RUNTIME_TOKEN_FILE; no token is copied into configuration.
"""
import json
import os
from pathlib import Path
import ssl
import sys
import urllib.request

CONFIG = Path(__file__).with_name("connection.json")


def request(method, path, value=None, content_type="application/json"):
    config = json.loads(CONFIG.read_text())
    ca = Path(__file__).with_name("ca.crt")
    context = ssl.create_default_context(cafile=str(ca)) if ca.read_text().strip() else ssl.create_default_context()
    token = Path(os.environ["EGREGON_RUNTIME_TOKEN_FILE"]).read_text().strip()
    headers = {"Authorization": "Bearer " + token, "Accept": "application/json"}
    if value is not None:
        headers["Content-Type"] = content_type
    req = urllib.request.Request(config["server"].rstrip("/") + path,
                                 data=None if value is None else json.dumps(value).encode(),
                                 headers=headers, method=method)
    with urllib.request.urlopen(req, context=context, timeout=30) as response:
        body = response.read()
        return json.loads(body) if body else None


def kubeconfig():
    config = json.loads(CONFIG.read_text())
    directory = Path(os.environ["EGREGON_RUNTIME_WORKDIR"]) / ".kcp"
    directory.mkdir(exist_ok=True)
    cluster = {"server": config["server"]}
    ca = Path(__file__).with_name("ca.crt")
    if ca.read_text().strip():
        cluster["certificate-authority"] = str(ca)
    target = directory / "config.json"
    target.write_text(json.dumps({
        "apiVersion": "v1", "kind": "Config",
        "clusters": [{"name": "workspace", "cluster": cluster}],
        "users": [{"name": "agent", "user": {"tokenFile": os.environ["EGREGON_RUNTIME_TOKEN_FILE"]}}],
        "contexts": [{"name": "workspace", "context": {"cluster": "workspace", "user": "agent", "namespace": config["namespace"]}}],
        "current-context": "workspace",
    }))
    print(target)


if __name__ == "__main__":
    if sys.argv[1:] != ["kubeconfig"]:
        raise SystemExit("usage: python3 /opt/egregon-example/native.py kubeconfig")
    kubeconfig()
