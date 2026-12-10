# Egregon examples

Portable examples drawn from the Egregon development installation, plus a small scripted workflow.

| Example | What it demonstrates |
| --- | --- |
| [Development team](development/) | Architect, implementation lead, reviewer and task workers; a configurable working repository, model routes, prompts and project memory. |
| [Chat](chat/) | A separately installed interactive chat with versioned ConfigMap prompts, explicit memory and smart compaction. |
| [Workflow](workflow/) | ExternalClient → Queue → an agent team; mounted Python scripts validate results, update ConfigMap state and route parallel steps. |
| [View](view/) | A semantic release board rendered from a ConfigMap, with stable nodes, links, detail levels and local filters. |
| [Watchdog](watchdog/) | Cheap scheduled idle detection followed by one bounded model diagnosis and an actionable handoff. |
| [Dispatcher](dispatcher/) | A separately installed coordinator for Git integration slots and task-memory merges. |

## Installation inputs

`config.example.jsonnet` is an editable configuration example, not credentials. Render it to a local JSON file and change the values before installing:

```sh
jsonnet config.example.jsonnet > config.local.json
```

- `namespace`: the namespace of this installation. Use a fresh namespace for independent installations.
- `repository`, `base_branch`, `project_instructions`: the project the development agents work on. This is **not** the Git source of these templates.
- `models`: model/Route/effort settings for each role, including memory workers and the planner. Routes and their provider credentials are prepared by the installation owner.
- `github`: references to the owner's GitHub HTTP and SSH ProtocolAdapters. Current service addresses and the SSH public frontend pin are read at runtime; upstream credentials stay at the adapters.
- `sandbox_image`: the Sandbox executor image supplied by your Egregon installation.
- `native_api`: the native kcp API origin and its public CA (empty CA uses the system trust store). Do not append a Workspace path: the renderer supplies the actual Workspace.
- `memory_routes`: existing rerank and embeddings Routes for examples that use project memory.
- `creator`: the Agent contact used by the persistent example agents; the native Run owner is always the actual caller of `invoke`.
- `source`: this repository and the revision to install. Pin a commit or release tag for a repeatable installation.

Do not copy the author's ProviderAuths, credentials, physical-cluster connections or private network addresses. The examples contain no host-SSH, physical-Kubernetes or root-Workspace adapter. GitHub adapter setup is described separately in `github-adapters/`.

## Register and launch

For **development, chat and dispatcher**, provision the shared memory host as namespace bootstrap. It is the same shared per-namespace Sandbox the source team uses; it starts only when a worker joins it. Keeping this lazy resource outside the setup Run avoids making an intentionally stopped host a sync-wave readiness barrier.

```sh
kubectl create namespace <namespace>  # a fresh namespace for this installation
jsonnet --ext-str-file project=config.local.json \
  --tla-str namespace_uid="$(kubectl get namespace <namespace> -o jsonpath='{.metadata.uid}')" \
  memory-host.jsonnet > memory-host.local.json
kubectl apply -f memory-host.local.json
```

The host has an ownerReference to the actual Namespace UID, in addition to the transient Agent membership references the platform maintains. This keeps the shared host alive between workers. The runtime ConfigMap mounted by the host is created by the setup below; no memory task is sent until setup and prerequisites are available. The namespace's ordinary deletion collects this namespaced host; if you keep the namespace, retire the unused host explicitly after all memory work closes.


Registration creates a source, not a running example:

```sh
jsonnet registration.jsonnet --tla-str example=development --tla-str-file config=config.local.json > registration.local.json
kubectl apply -f registration.local.json
```

The setup source can emit namespace/Workspace-scoped configuration. Invoke it as an authorised **User or ClusterAgent**, using the source's current help. A namespaced Agent cannot create a ClusterTemplateRun by virtue of being an administrator. Do not apply a Run manifest or fabricate its owner.

```sh
egregon help clustertemplate/<namespace>-development-setup/invoke
egregon clustertemplate/<namespace>-development-setup/invoke \
  --bind template_run=clustertemplaterun:<namespace>-development \
  --args '{"run_kind":"ClusterTemplateRun","run_name":"<namespace>-development","parameters":{},"syncPolicy":{"automated":{"enabled":true,"prune":true,"selfHeal":true}}}'
```

Record the returned Run UID and inspect its actual synchronization/readiness. A creation receipt is not a successful deployment. The development team's later task Runs are namespaced and launched by their actual assigning Agents through `invoke`.

The **View** and **watchdog** have their own instructions for an existing namespace and mutable inputs. Do not install two setups that both declare the same namespace's shared objects under different Runs.

## Permissions and cleanup

The development team, development chat and dispatcher preserve the source team's **Workspace-administrative** model. Role responsibilities are not IAM boundaries. A shared Sandbox is also not an OS isolation boundary: members share the host and may access one another’s files and credentials; use separate Sandboxes for mutually untrusted participants. This example is for an installation owner who deliberately grants those rights; it does not claim to be a least-privilege production team.

The workflow and watchdog use narrower grants. A View publishes no viewing grants by itself; its owner grants access to the intended audience.

Delete personally created Runs through the `template-runs` MCP (`egregon run delete`), not raw API deletion. Finish task work and pending memory operations first; preserve shared resources used by other Runs. Check cleanup completion rather than treating `delete_accepted` as removal of all resources. The View's separately maintained input and operator-created integration bindings have explicit cleanup instructions in their example.

## Source

The original role prompts, watchdog detector, compaction instructions and memory mechanisms come from `zefir01/ai-platform` revision `eace10d0ad3d4b7df0b30d0d94e056bd177c8ae1`. Installation-specific inputs are being separated from those mechanisms. Kubernetes helper functions reuse the public bootstrap library from `zefir01/egregon-bootstrap-templates` revision `1770a9b10ae59ff4e5ddace6b4c3192760adaad2`.

