# Development team

This is the existing development-team organisation, not a new toy process. The example's complexity comes from its real roles and memory, not from an installer hiding its agents.

## Reading order

- `main.jsonnet`: namespace, native API ConfigMap, permissions, skill ConfigMaps, Git sources for child role Templates, the creator chat and the persistent dispatcher. Both Agents and their prompt lists are declared here.
- `architect/main.jsonnet`: one task Sandbox, task context/group and three explicit Agent declarations: architect, implementation lead and reviewer.
- `implementer/main.jsonnet`, `researcher/main.jsonnet`, `qa/main.jsonnet`: the actual child Agent, prompt files and lifecycle resources. They reference the task Sandbox, not another role constructor.
- `prompts/`: the shared and role-specific instructions; `chat/prompts/` contains the coordinator's own role texts.
- `skills/`: skills mounted as ConfigMaps by `main.jsonnet`.
- `memory/`: the explicit project/task memory subsystem. Start with `memory/README.md` and `memory/bank-and-policies.libsonnet` when studying memory; it is not needed to understand the simple chat example.

`context.libsonnet` derives task addresses. It creates no agents. The shared `lib/` constructors handle ordinary platform resource mechanics. There is no `setup` object or hidden `team.actor` constructor.

## Configure

Use this folder's `config.example.jsonnet`. Set the working GitHub repository and base branch, project instructions, explicit model Routes, GitHub adapter references, the native API's public server/CA and memory reranking/embedding Routes. Git credentials remain in the installation's adapters.

The `openai` and `anthropic` references in `config.example.jsonnet` are placeholders, not installed Routes. Set both or assign an explicit Route to each role. Each role can omit `model` for the ID shown in the sample. The implementer effort comes from the selected `implementer-medium`, `implementer-high` or `implementer-xhigh` Template.

`models.memory` configures extraction and keepers, `models.reflect` configures Low and MM (including helpers and selection), and `models.reflect_researcher` configures the separate researcher and its helper. Older configurations with just `models.memory` share that explicit block across all three groups. A supplied group must contain its own Route. `models.planner` is separate, as are the reranking and embedding Routes.

Prompt files use explicit named placeholders where a namespace/project value is needed. Their call sites show those values. There is no runtime search-and-replace of inherited instructions.

## Install

The memory host is a lazy shared environment: it is normally Suspended when no worker is running. It is therefore namespace bootstrap, not an output that blocks a TemplateRun sync wave.

```sh
jsonnet development/config.example.jsonnet > development.local.json
# Edit public settings and pin source.revision.
kubectl create namespace <configured-namespace>
jsonnet --ext-str-file config=development.local.json \
  --tla-str namespace_uid="$(kubectl get namespace <configured-namespace> -o jsonpath='{.metadata.uid}')" \
  development/memory/host.jsonnet > memory-host.local.json
kubectl apply -f memory-host.local.json
jsonnet registration.jsonnet --tla-str example=development \
  --tla-str-file config=development.local.json > development-source.local.json
kubectl apply -f development-source.local.json
# Read the resulting ClusterTemplate invoke help and invoke it normally.
```

The setup supplies the host's native API ConfigMap. The host keeps a real Namespace ownerReference, so collecting the last temporary memory worker does not collect the host. Do not reuse a Namespace UID after recreating that namespace.

## Try a task

Ask the installed chat to launch a bounded task with the architect Template, giving the real human owner, Events destination, goal, work repository, base revision and delivery constraints. Its `template-launch` skill describes the complete-assignment handoff and personal invoke.

For a disposable check, request a tiny Python function and three concrete input/output cases on a temporary branch, explicitly without a main merge or rollout. Architect, lead and reviewer remain responsible for their normal work. Do not invent a reviewer chunk-closure gate: the reviewer has `retain=false`; the architect preserves its verdict in its own published outcome.

Memory processing readiness and merge outcomes must be reported as observed. A `no_changes` merge with zero selected models is not a test of nonempty MM merge.

## Lifecycle and trust

These roles keep the original Workspace-administrator model; their responsibilities are not IAM isolation. All task roles share one task Sandbox. The creator deletes the task Run through MCP after its actual handoff. Stop/delete a separately installed watchdog before deleting the team setup that owns its namespace. Delete the setup through MCP; the namespace-owned shared memory host follows the namespace lifecycle.
