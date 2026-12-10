#!/usr/bin/env python3
"""Cheap native-state detector. Only --tick may message this watchdog Agent."""
import argparse
import datetime as dt
import fcntl
import hashlib
import json
import os
from pathlib import Path
import ssl
import subprocess
import sys
import tempfile
import time
import urllib.parse
import urllib.request

TASK = "development.egregon.ai/task"
ROLE = "development.egregon.ai/role"
ROLES = {"architect", "implementation-lead", "reviewer", "implementer", "researcher", "qa"}


def atomic_write(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=".watchdog-", dir=path.parent)
    try:
        with os.fdopen(fd, "w") as out:
            out.write(value)
            out.flush()
            os.fsync(out.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


class Native:
    def __init__(self, config):
        self.config = config
        self.context = ssl.create_default_context(cadata=config["ca"] or None)
        self.base = config["server"].rstrip("/")

    def get(self, path):
        # Read the member's rotating token at each request. Never persist or print it.
        token = Path(os.environ["EGREGON_RUNTIME_TOKEN_FILE"]).read_text().strip()
        request = urllib.request.Request(self.base + path, headers={"Authorization": "Bearer " + token})
        with urllib.request.urlopen(request, context=self.context, timeout=20) as response:
            return json.load(response)

    def list(self, resource):
        ns = urllib.parse.quote(self.config["namespace"], safe="")
        path = f"/apis/egregon.ai/v1alpha1/namespaces/{ns}/{resource}"
        items, cursor = [], ""
        while True:
            page = self.get(path + "?" + urllib.parse.urlencode({"limit": 500, "continue": cursor}))
            items.extend(page["items"])
            cursor = page.get("metadata", {}).get("continue", "")
            if not cursor:
                return items


def owned_by(obj, uid):
    return any(ref.get("uid") == uid for ref in obj["metadata"].get("ownerReferences", []))


def root_of(obj, objects):
    """Follow native Agent/Run owner lifetimes, not a task-name prefix."""
    pending, seen, roots = [obj], set(), set()
    while pending:
        current = pending.pop()
        uid = current["metadata"]["uid"]
        if uid in seen:
            continue
        seen.add(uid)
        spec = current.get("spec", {})
        if current.get("kind") == "TemplateRun" and spec.get("template_kind", "Template") == "Template" and spec.get("template_name") == "architect":
            roots.add(uid)
            continue
        for ref in current["metadata"].get("ownerReferences", []):
            if ref.get("kind") in {"Agent", "TemplateRun"} and ref.get("uid") in objects:
                pending.append(objects[ref["uid"]])
    return next(iter(roots)) if len(roots) == 1 else None


def evaluate(agents, runs, config):
    objects = {x["metadata"]["uid"]: x for x in agents + runs}
    groups = {}
    for architect in agents:
        meta = architect["metadata"]
        if meta.get("labels", {}).get(ROLE) != "architect" or meta.get("deletionTimestamp"):
            continue
        root_uid = root_of(architect, objects)
        if not root_uid:
            continue
        root = objects[root_uid]
        if root["metadata"].get("deletionTimestamp"):
            continue
        members = [a for a in agents if root_of(a, objects) == root_uid]
        child_runs = [r for r in runs if root_of(r, objects) == root_uid]
        reasons = []
        role_set = {a["metadata"].get("labels", {}).get(ROLE) for a in members}
        if not {"architect", "implementation-lead", "reviewer"}.issubset(role_set):
            reasons.append("core team membership incomplete")
        actual_names = {a["metadata"]["name"] for a in members}
        for run in child_runs:
            meta, status = run["metadata"], run.get("status", {})
            if meta.get("deletionTimestamp"):
                reasons.append("child Run deleting")
            if status.get("sync", {}).get("status") != "Synced" or status.get("operationState", {}).get("phase") != "Succeeded":
                reasons.append("Run deployment not settled")
            for resource in status.get("resources", []):
                if resource.get("kind") == "Agent" and resource.get("name") not in actual_names:
                    reasons.append("declared Agent missing")
        snapshot = []
        for a in sorted(members, key=lambda a: a["metadata"]["uid"]):
            meta, spec, status = a["metadata"], a.get("spec", {}), a.get("status", {})
            execution, background = status.get("execution", {}), status.get("background", {})
            name = meta["name"]
            if meta.get("deletionTimestamp") or spec.get("suspend"):
                reasons.append(name + ": suspended/deleting")
            if status.get("activity", {}).get("state") != "Idle":
                reasons.append(name + ": activity not known Idle")
            if execution.get("state") not in {"Idle", "Completed", "Failed"} or execution.get("wait") or status.get("current_turn"):
                reasons.append(name + ": active/waiting/cancelled/unknown execution")
            sources = background.get("sources", {})
            if background.get("active_count") != 0 or any(
                sources.get(s, {}).get("available") is not True or sources[s].get("active_count") != 0
                for s in ("sandbox", "deferred_mcp", "reflect")
            ):
                reasons.append(name + ": background nonzero/unavailable")
            ready = next((c for c in status.get("conditions", []) if c.get("type") == "Ready"), {})
            if ready.get("status") != "True":
                reasons.append(name + ": runtime/configuration not ready")
            last = status.get("last_turn", {})
            snapshot.append({"name": name, "uid": meta["uid"], "role": meta.get("labels", {}).get(ROLE),
                             "last_turn_id": last.get("id"), "last_turn_outcome": last.get("outcome"),
                             "execution_state": execution.get("state"), "completion_id": execution.get("completion_id")})
        fingerprint = hashlib.sha256(json.dumps([root_uid, snapshot], sort_keys=True).encode()).hexdigest()
        groups[root_uid] = {"run": root["metadata"]["name"], "run_uid": root_uid,
                            "namespace": config["namespace"], "fingerprint": fingerprint,
                            "quiet": not reasons, "reasons": sorted(set(reasons)), "members": snapshot}
    return groups


def plan(previous, groups, now, idle_seconds):
    """One notice per unchanged team state; the model never acknowledges it."""
    current, due = {}, []
    for uid, group in groups.items():
        old = previous.get(uid, {})
        row = dict(old)
        if not group["quiet"]:
            row.pop("candidate", None)
            row.pop("first_idle_at", None)
        else:
            fingerprint = group["fingerprint"]
            if row.get("candidate") != fingerprint:
                row["candidate"] = fingerprint
                row["first_idle_at"] = now
            if (now - row["first_idle_at"] >= idle_seconds and
                    row.get("notified") != fingerprint and now >= row.get("retry_at", 0)):
                due.append(uid)
        current[uid] = row
    return current, due


def send_result(process):
    if process.returncode == 3:
        return "refused", None
    try:
        result = json.loads(process.stdout)
        payload = result.get("structuredContent", result)
        if "status" not in payload and result.get("content"):
            payload = json.loads(result["content"][0]["text"])
        if process.returncode == 0 and payload.get("status") == "published":
            return "published", payload.get("message_id")
    except (ValueError, TypeError, KeyError, IndexError):
        pass
    return "unknown", None


def notification(group, since):
    context = dict(group, idle_since=dt.datetime.fromtimestamp(since, dt.timezone.utc).isoformat())
    context.pop("reasons", None)
    return ("@this\nWATCHDOG_IDLE_CANDIDATE\n" + json.dumps(context, ensure_ascii=False) +
            "\nThe detector observed a quiet team, not proven deadlock. Recheck with --inspect-team, then read the relevant transcripts. "
            "If there is no clear legitimate reason for the inactivity, notify the exact current implementation lead. "
            "Do not acknowledge or edit detector state: notification deduplication is entirely automatic.")


def state_scope(agent, namespace):
    return {"namespace": namespace, "watchdog_uid": agent["metadata"]["uid"]}


def load_state(path, scope):
    stored = json.loads(path.read_text()) if path.exists() else {"scope": scope, "teams": {}}
    previous = stored.get("scope")
    if previous == scope:
        return stored
    # Earlier scopes also stored the server URL or Workspace. Neither is needed
    # to match the live Agent's namespace and UID. Preserve notification outcomes.
    matches = (isinstance(previous, dict) and
               {key: previous.get(key) for key in scope} == scope)
    if (matches or (isinstance(previous, list) and len(previous) == 3 and
                    previous[1:] == [scope["namespace"], scope["watchdog_uid"]])):
        stored["scope"] = scope
        return stored
    raise RuntimeError("detector state belongs to a different watchdog lifetime/scope")


def tick(native, config, work, dry_run=False, inspect_uid=None):
    # Complete LISTs or fail. A failed/partial read must never clear dedup state.
    agents, runs = native.list("agents"), native.list("templateruns")
    groups = evaluate(agents, runs, config)
    if inspect_uid is not None:
        print(json.dumps(groups.get(inspect_uid, {"run_uid": inspect_uid, "quiet": False, "reasons": ["team absent or ownership unknown"]}), ensure_ascii=False))
        return
    own = [a for a in agents if a["metadata"]["name"] == config["name"]]
    if len(own) != 1 or own[0]["metadata"].get("deletionTimestamp"):
        raise RuntimeError("watchdog Agent lifetime is unavailable")
    scope = state_scope(own[0], config["namespace"])
    folder = work / ".egregon" / "watchdog"
    state_path = folder / "state.json"
    if dry_run:
        # Validate compatibility too, but leave any legacy migration to --tick.
        load_state(state_path, scope)
        print(json.dumps(list(groups.values()), ensure_ascii=False))
        return
    folder.mkdir(parents=True, exist_ok=True)
    with (folder / "lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        stored = load_state(state_path, scope)
        state, due = plan(stored["teams"], groups, time.time(), config["idle_seconds"])
        def save():
            atomic_write(state_path, json.dumps({"scope": scope, "teams": state}, ensure_ascii=False))
        save()
        for uid in due:
            row, group = state[uid], groups[uid]
            # Mark BEFORE send. A crash/timeout may be unknown, never an automatic duplicate.
            row.update(notified=group["fingerprint"], delivery="sending", attempted_at=time.time())
            save()
            args = {"namespace": config["namespace"], "name": config["name"], "uid": own[0]["metadata"]["uid"],
                    "text": notification(group, row["first_idle_at"])}
            try:
                process = subprocess.run(["egregon", "static/SendMessage", "--args", json.dumps(args, ensure_ascii=False)],
                                         capture_output=True, text=True, timeout=120)
                outcome, message_id = send_result(process)
            except OSError:
                outcome, message_id = "refused", None  # CLI could not be started.
            except subprocess.TimeoutExpired:
                outcome, message_id = "unknown", None
            row.update(delivery=outcome, message_id=message_id)
            if outcome == "refused":
                row.pop("notified", None)
                row["retry_at"] = time.time() + 300
            save()
            print(json.dumps({"run": group["run"], "episode": group["fingerprint"], "delivery": outcome, "message_id": message_id}), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, default=Path("/opt/egregon-watchdog/config.json"))
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--tick", action="store_true")
    mode.add_argument("--check", action="store_true", help="read-only snapshot, no state changes or messages")
    mode.add_argument("--inspect-team", metavar="RUN_UID", help="read-only recheck of one episode")
    args = parser.parse_args()
    work = Path(os.environ["EGREGON_RUNTIME_WORKDIR"])
    config = json.loads(args.config.read_text())
    tick(Native(config), config, work, args.check, args.inspect_team)


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print("watchdog:", type(exc).__name__, str(exc), file=sys.stderr)
        sys.exit(1)
