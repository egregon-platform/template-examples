# Development team: namespaced Runs through CLI/MCP

Use this skill for the development role Templates. Its published address is `development/development-team-skills/template-launch`. It defines the team-specific assignment and lifecycle procedure: launch only through personal `invoke`, delete through the `template-runs` MCP. The general `development/development-skills/template-launch` provides no administrative alternative.

## Scope and authority

The current team deployment, its task memory and all role outputs live in namespace `development`. A team Agent personally invokes a source through `egregon template/development/<source>/invoke`, creating a **TemplateRun in its own namespace**. The Template-controller confirms the caller and writes the native ownerReference. Do not supply a fabricated owner or replace a failed personal launch with an ownerless administrative Run.

Role Agents retain full administration of their current kcp Workspace, including all namespaces and non-resource access. The installation’s administrative AgentsGroup supplies these rights through a native Group binding. A worker Run does not create personal ClusterRoles or ClusterRoleBindings. These Workspace rights do not change the upstream identity of an infrastructure ProtocolAdapter.

Use the actual addresses in your deployment/task context. Personal invoke cannot move an ordinary Agent's child Run into another namespace; the installed role sources output resources in their configured namespace. A mismatched caller/Run/output namespace is an error to resolve, not a reason to impersonate another creator or bypass invoke. A reference to a shared Route, Bucket or Template is not an output to recreate.

## Sources and assignment parameters

Read `egregon --help` and `egregon help template/development/<source>/invoke` for the current callable contract. Source selection and Run identity are separate: one source can have many Runs.

| Source | Required string TLAs |
|---|---|
| `architect` | task_id, title, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name |
| `implementer-medium`, `implementer-high`, `implementer-xhigh` | name, task_id, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name |
| `researcher`, `qa` | name, task_id, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name |
| `dispatcher` | managed by `development/init`, not a per-task launch |

For a new task, choose a short, meaningful, stable `task_id`, such as `memory-search` or `authz-cache-fix`, rather than a UUID. Use lowercase letters, digits and hyphens, start and end with a letter or digit, and keep it within the schema limit of 40 characters. Choose a distinct name for each task; add a short meaningful qualifier or numeric suffix when needed. Keep that identity throughout the task and include the complete approved assignment, exact repository/source revision, scope and verification boundary. The architect source creates the architect, implementation lead and reviewer and supplies the initial assignment to all three; do not repeat it with SendMessage to start them again.

Include the human task owner's actual User name and Workspace in the full assignment, and the verified Events destination when available. This is distinct from creator_namespace/creator_name, which identify the launching Agent and owner of cleanup. The architect receives the assignment, not this chat's human-author metadata. If the human identity or Events destination cannot be established, state the gap and resolve it through the creator rather than guessing; no additional TLA is needed.

Deliver the Markdown file's complete contents in `parameters.directory.jsonnet.tlas`, as the string `value` of the entry whose `name` is `assignment` and whose `code` is `false`. The exact file-reading and invocation commands are below. Do not substitute a Git URL, repository path, issue link, document link or any other location for the assignment itself. Source and supporting-material references may supplement the full assignment, but the team must not have to fetch another document to discover what it has been asked to do. The file path is input to the local CLI; its contents, not a reference to that file, are delivered to the team.

The architect's Run owns one Sandbox named `<task_id>-sandbox`, with one PVC. The architect, implementation lead, reviewer and later implementer/researcher/QA Runs use it; different task IDs have different Sandboxes. Each Agent still has its own member directory and runtime identity. The default Sandbox budget is shared by the team: memory request 128Mi / limit 256Mi, CPU request 100m / limit 500m. The architect Template also accepts optional string TLAs `sandbox_cpu_limit` and `sandbox_memory_limit` (`code: false`), for example `2` and `4Gi`. These change only that task's shared Sandbox limits; requests and other teams' defaults stay unchanged. For an existing Run, its direct owner changes the TLAs through `egregon run patch`, preserving every existing TLA, especially the full assignment: JSON Merge Patch replaces the entire `tlas` array. Coordinate a shared-team idle point before resizing, since applying resources can restart the executor. Do not patch the generated Sandbox or recreate the Run. The independent dispatcher is not attached to a team's Sandbox.

For a child, read the existing `<task_id>-context` ConfigMap and preserve the task_id, dispatcher and memory context. Set creator_namespace/creator_name to the **actual assigning Agent**, not automatically to the original chat or dispatcher. The caller, child Run and completion subscription of a personal team launch are in `development`.

The implementation lead launches implementers; the architect assigns QA; the architect or implementation lead can launch a bounded researcher. Do not create a new dispatcher per task. Reuse the dispatcher address in context. The development setup owns the persistent dispatcher independently of task Runs. Do not delete it with a task; its owner removes the setup after all work has closed.

## Create through the Template-controller MCP

### Required launch envelope for every team Agent

Every architect, implementer, researcher and QA launch must explicitly include top-level `run_kind: "TemplateRun"`, `run_namespace`, `run_name`, `parameters` and `syncPolicy`. Set `syncPolicy.automated` to `{"enabled": true, "prune": true, "selfHeal": true}`. These are fields of the **invoke request**, alongside `parameters`, not Jsonnet TLAs and not nested under `spec`.

Keep this complete envelope when adapting an example for a child Agent. The API defaults an omitted `run_kind` to `TemplateRun`, but omitting `syncPolicy.automated` does not enable automatic deployment: a Run can be created without starting its Agents. Before invoking, check the generated JSON itself for these fields; a creation receipt alone is not a completed Agent launch.

### Launch the architect with a Markdown assignment

The architect Template takes seven required string arguments: `task_id`, `title`, `assignment`, `dispatcher_namespace`, `dispatcher_name`, `creator_namespace` and `creator_name`. There is no `--assignment-file` option on `invoke`, and `--args @$EGREGON_RUNTIME_WORKDIR/task.md` would be invalid: `--args` reads a JSON object, not raw Markdown. Read the Markdown locally and embed its contents in that object. Do not put the filename or a URL in `assignment`.

The assignment entry has this exact shape inside the invocation JSON:

```json
{
  "parameters": {
    "directory": {
      "jsonnet": {
        "tlas": [
          {"name": "assignment", "value": "<complete Markdown text>", "code": false}
        ]
      }
    }
  }
}
```

This fragment shows the assignment field only; the executable example below supplies all seven required arguments and the Run identity.

Use the complete approved task in `$EGREGON_RUNTIME_WORKDIR/assignment.md`, reusing its existing file when available. In this example the task is `memory-search`, its Run is `memory-search`, and the caller is `development/chat`. Replace these examples, the title, dispatcher address and assignment path with the actual values; `creator_name` must identify the calling Agent, not always `chat`. The renderer substitutes `$VARIABLE` in string arguments, so the script escapes every `$` as `$$` exactly once when building the transport JSON. Do not pre-escape or otherwise rewrite the original Markdown.

```bash
set -euo pipefail
export TASK_ID=memory-search NAMESPACE=development RUN=memory-search
export TASK_TITLE='Improve memory search'
export CREATOR_NAMESPACE=development CREATOR_NAME=chat
export DISPATCHER_NAMESPACE=development DISPATCHER_NAME=dispatcher
export ASSIGNMENT_FILE=$EGREGON_RUNTIME_WORKDIR/assignment.md
python3 - <<'PYTHON' > $EGREGON_RUNTIME_WORKDIR/invoke.json
import json, os, pathlib
parameters = {
    'task_id': os.environ['TASK_ID'],
    'title': os.environ['TASK_TITLE'],
    'assignment': pathlib.Path(os.environ['ASSIGNMENT_FILE']).read_text(encoding='utf-8'),
    'dispatcher_namespace': os.environ['DISPATCHER_NAMESPACE'],
    'dispatcher_name': os.environ['DISPATCHER_NAME'],
    'creator_namespace': os.environ['CREATOR_NAMESPACE'],
    'creator_name': os.environ['CREATOR_NAME'],
}
print(json.dumps({
    'run_kind': 'TemplateRun',
    'run_namespace': os.environ['NAMESPACE'],
    'run_name': os.environ['RUN'],
    'parameters': {'directory': {'jsonnet': {'tlas': [
        {'name': name, 'value': value.replace('$', '$$'), 'code': False}
        for name, value in parameters.items()
    ]}}},
    'syncPolicy': {'automated': {'enabled': True, 'prune': True, 'selfHeal': True}},
}, ensure_ascii=False))
PYTHON
egregon template/development/architect/invoke \
  --bind "template_run=templaterun:$NAMESPACE/$RUN" \
  --args @$EGREGON_RUNTIME_WORKDIR/invoke.json \
  --result-file "$EGREGON_RUNTIME_WORKDIR/$RUN-invoke.json"
```

`--args @$EGREGON_RUNTIME_WORKDIR/invoke.json` is the specific CLI argument that reads the local payload file. Its complete JSON is sent to `invoke`; the assignment does not depend on the recipients having access to either local file. Preserve Markdown text, newlines and code fences; JSON encoding handles quoting. These files are invocation inputs, not additional reports or archival artifacts.

The `architect/main.jsonnet` function receives `assignment` and passes it unchanged to all three `team.actor` calls. `team/agents.libsonnet` stores it as part `90-assignment` of each of the **three** Agents' own private prompt ConfigMap (prefixed with `Initial assignment supplied by your creator:`), which the Agent references through `spec.prompts_selectors` (`parts`, `required: true`); the Agent resource itself carries no prompt text. The runtime composes the referenced text before the first model call. Thus `<task_id>-architect`, `<task_id>-implementation-lead` and `<task_id>-reviewer` all receive the complete task in their initial prompts and autostart; do not send another message containing the assignment to start them.

For implementer, researcher or QA launches, use their source from the table and retain the **entire request envelope** from the example: `run_kind: "TemplateRun"`, `run_namespace`, `run_name`, `parameters` and `syncPolicy.automated` with all three flags true. Change the Run name and selected source; inside the TLA dictionary replace `title` with the worker's `name`, preserve the parent task's `task_id` and dispatcher, and set the actual assigning Agent as creator. Read that worker's complete Markdown assignment into `assignment`. Do not reconstruct a shortened request containing only the namespace, name and TLAs. Pass the complete resulting JSON file with `--args @...`.

The `template_run` binding has no UID before creation and must match run_namespace/run_name. The native creator/owner is determined by the service; no `spec.creator` or ownerReferences are injected by this script.

For these team launches, do not use `kubectl create/apply` to create the Run, call a raw create endpoint, or choose ClusterTemplateRun just to get around a refusal. Delete team Runs only through the `template-runs` MCP as described below; do not use a raw delete endpoint or kubectl deletion. Native Kubernetes APIs remain available for inspection and unrelated infrastructure tasks; full admin is not a change to the personal invoke/MCP cleanup contract.

Inspect the outcome and record the returned Run kind/namespace/name/UID. A confirmed CREATE is not resource readiness or successful model work. A failed call needs its actual diagnosis. For an unknown outcome (CLI exit 7), retain call_id and the same Run identity; do not blindly retry under a new name or launch a second copy. Inspect the known identity and resolve uncertainty before another effect. An existing Run is not automatically yours to replace.

### Repair an omitted automated policy without recreating the Run

If no expected Agents appeared, inspect the recorded Run's UID, ownership, `spec.syncPolicy` and status. A Run left `Missing`/`OutOfSync` without an operation can be caused by missing automated sync; establish that cause rather than assuming it from status alone. If the existing Run is the same lifetime you created and its automated policy was omitted, read `egregon help run patch` and repair it through the owner-scoped MCP:

```bash
egregon run patch "$RUN" -n "$NAMESPACE" \
  --patch '{"syncPolicy":{"automated":{"enabled":true,"prune":true,"selfHeal":true}}}'
```

The patch supplies editable fields directly, without a `spec` wrapper. Preserve the existing Run, assignment and unrelated fields; do not create a second Run or use `kubectl patch` as the repair path. `updated` confirms acceptance of the configuration, not completed rendering or Agent startup. Use the readiness inspection below for the actual outcome. An `access_denied` refusal or unknown write outcome must be resolved, not bypassed or blindly retried.

## Chat's role after handing off a task

Once the assignment has been handed to the architect, the architect and its team own execution. The originating chat is the user interface, not another supervisor: do not monitor their work, independently recheck their reports, request routine progress updates, or issue your own implementation commands, requirements or restrictions. The launch diagnostics and cleanup procedures in this skill do not authorize ongoing supervision or a second acceptance review by the chat.

The architect sends decision-ready human questions directly to the assigned user's Events; questions needing information, research or developed discussion go to the creator chat. The chat resolves established questions without interrupting the human, researches material gaps, or authors its own self-contained Events question. Explain the goal, context, alternatives, consequences and reasons without assuming the human has read team chats; do not merely forward a terse question. Use single-use A2UI requests, with requires_answer for decisions, following the echo-a2ui skill and role prompts. The form's author receives the answer and conveys the decision faithfully to those whose work it changes. Do not ask the same question in parallel through both authors or add your own product constraints. This permits resolving the question, not taking over execution.

The architect's full technical final report still goes to the creator after confirmed Canon and Reality merges. After the normal cleanup below, the creator publishes a human-readable single-use completion report to Events under its own identity, so acknowledgement remains possible after the architect is deleted. Explain the result and limitations, not only revisions and cleanup. An acknowledgement action is not a new product-acceptance or deletion gate. Any explicitly requested personal acceptance must happen before closure, not be inferred from reading the final notification.

## Readiness and handoff

Use the native client below when Run status is needed; do not dump the full assignment or all prompts just to inspect readiness.

```bash
kubectl --kubeconfig "$EGREGON_RUNTIME_WORKDIR/.kcp/config.json" -n "$NAMESPACE" get templaterun "$RUN" \
  -o jsonpath='{.metadata.uid}{"\n"}{.metadata.ownerReferences}{"\n"}{.status.sync.status}{"\n"}{.status.health.status}{"\n"}{.status.operationState.phase}{"\n"}'
```

Check relevant conditions/outputs when startup has failed or when your assignment requires verifying launch. Normal success is interpreted according to the tool contract, not by repeatedly checking every underlying operation. The Run owns its outputs; the initiating Agent owns the Run. Keep the parent alive while dependent child work is still needed.

Implementer and researcher final reports are delivered by their completed lifecycle subscriptions. They use the Complete/Wait protocol in their role prompt and do not send a duplicate final report with SendMessage. Questions and material intermediate findings still use addressed messages. QA and core-role delivery follow their own role instructions. Message publication, event delivery, result acceptance and recipient processing are different events.

## Native client for inspection

The installation supplies public API coordinates and a CA in the mounted runtime ConfigMap. Prepare your own member-local kubeconfig, which references the platform's rotating tokenFile:

```sh
python3 /opt/egregon-example/native.py kubeconfig
export KUBECONFIG="$EGREGON_RUNTIME_WORKDIR/.kcp/config.json"
```

The Workspace is injected by the Template renderer, not entered as a fixed tenant name. Inspect the actual configured server and namespace before operating resources. Do not copy the token or disable TLS verification. No host, physical Kubernetes or other-Workspace adapter is provided by this example.

## Completion and cleanup

Ending an Agent turn does not delete its Run. The actual assigning Agent deletes a child Run through `clustermcp/template-runs/delete_run` after the required result has been delivered and dependent work is finished. `egregon run delete` is the short CLI form of this same MCP. Read its current help. Match the Run kind/namespace/name/UID to the launch receipt before cleanup; a same-name replacement is not that lifetime. The MCP admits the direct owner or a calling Agent/ClusterAgent that itself (or through its agents group) holds the native `delete` right on that exact Run, and applies native UID/resourceVersion guards to the Run it reads; sufficient native RBAC would admit a non-owner, but by team process the child Run is still deleted by the actual assigning Agent, and administrative capability does not cancel that rule. It has no caller-supplied Run UID argument: `--target-uid` pins the MCP, not the Run. The inspection and call are not one atomic operation. Wait for normal finalizers/GC rather than removing them manually.

```bash
set -euo pipefail
: "${NAMESPACE:?Use the recorded Run namespace}"
: "${RUN:?Use the recorded Run name}"
: "${RUN_UID:?Use the UID recorded at creation, not a replacement UID}"
CURRENT_UID=$(kubectl --kubeconfig "$EGREGON_RUNTIME_WORKDIR/.kcp/config.json" -n "$NAMESPACE" \
  get templaterun "$RUN" -o jsonpath='{.metadata.uid}')
if [ "$CURRENT_UID" != "$RUN_UID" ]; then
  echo "Run lifetime changed; stop cleanup" >&2
  exit 1
fi
egregon help clustermcp/template-runs/delete_run
egregon run delete "$RUN" -n "$NAMESPACE"
```

Inspect the MCP outcome. `delete_accepted` means deletion was accepted, not that the Run or its outputs have disappeared. Once acceptance is confirmed, use native reads/watch/wait to establish completion when needed, for example:

```bash
kubectl --kubeconfig "$EGREGON_RUNTIME_WORKDIR/.kcp/config.json" -n "$NAMESPACE" \
  wait --for=delete "templaterun/$RUN" --timeout=120s
```

A conflict or `access_denied` refusal is a blocker to diagnose, not permission to switch to administrative deletion, edit ownership or remove guards. An unavailable MCP is not an administrative fallback condition. CLI exit 7 or `write_outcome: unknown` does not confirm success or failure; retain the identity and inspect the actual state instead of blindly repeating the write. If deletion times out, inspect remaining finalizers/holds and report the real blocker; timeout does not authorize force cleanup.

The architect creates subject MMs only for important topics not already covered by existing models; it does not create task-root MMs or fork models by hand. After technical delivery, product acceptance and substantive chunk closure, it sends the dispatcher known subject MM IDs and the exact merge filters. The dispatcher waits for memory processing, merges Canon and Reality and confirms the outcome to the architect. No new MM is required merely to complete a task. Only after that confirmation does the architect send its final report. The original task creator then deletes the main **TemplateRun** through MCP; normal ownership cleanup removes its scaffolding. The architect does not delete its own Run. Do not delete a parent early and cascade unfinished children or memory acceptance.

Team work uses `TemplateRun` in the recorded namespace, not `ClusterTemplateRun`. Preserve shared banks, accepted knowledge, the init-managed persistent dispatcher and unrelated Runs. An old ownerless or differently owned Run is not a reason to bypass MCP or recreate a live Agent: report the concrete ownership blocker to its responsible owner.
