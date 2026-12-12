# Egregon template examples

Start with **[chat](chat/)**. Its `main.jsonnet` declares an Agent, the texts it receives, a readable skill, its Sandbox and its permissions on one page.

| Example | What to open | What it demonstrates |
| --- | --- | --- |
| [Chat](chat/) | `chat/main.jsonnet` | Model + Route, prompts, a skill ConfigMap, tools in a Sandbox. No development-team or memory installation. |
| [Workflow](workflow/) | `workflow/main.jsonnet`, then `workflow/worker/main.jsonnet` | ExternalClient → Queue → four explicitly declared agents; Python owns validation and transitions. |
| [View](view/) | `view/main.jsonnet`, `view/view.jsonnet` | A visual board projected from an ordinary ConfigMap. |
| [Watchdog](watchdog/) | `watchdog/main.jsonnet` | Scheduled Python observation and an agent that diagnoses a quiet team. |
| [Dispatcher](dispatcher/) | `dispatcher/main.jsonnet` | An explicit persistent agent coordinating one integration slot and memory handoffs. |
| [Development team](development/) | `development/main.jsonnet`, then `development/architect/main.jsonnet` | The existing coordinator/architect/lead/reviewer/worker organisation and project/task memory. |

Each folder contains its own `config.example.jsonnet`, role texts and scripts. The `lib/` folder contains platform resource constructors, not a hidden example installer. An `egregon.agent(...)` call creates the Agent and its private prompt ConfigMaps; the prompt parts supplied by the example are written at that call site. Its standard identity, messaging and compaction instructions are in `lib/prompts/`.

## Configure and launch one example

Prerequisites: an Egregon Workspace, an authorised model Route, a Sandbox image compatible with that installation, native `kubectl` access, and the `egregon` CLI. Use a human or ClusterAgent identity when launching a ClusterTemplateRun; an ordinary Agent launches namespaced TemplateRuns in its own namespace.

For the chat:

```sh
jsonnet chat/config.example.jsonnet > chat.local.json
# Edit the public settings: namespace, Route and Sandbox image. Keep the model or override it.
# Set source.revision to a commit or release tag for a reproducible installation.
jsonnet registration.jsonnet --tla-str example=chat \
  --tla-str-file config=chat.local.json > chat-source.local.json
kubectl apply -f chat-source.local.json

egregon help clustertemplate/example-chat-chat-setup/invoke
# Invoke that source through its MCP using the current help.
```

`registration.jsonnet` only declares the ClusterTemplate's Git source and supplies the configuration. It does not create an Agent or assemble other examples. The Template-controller renders the selected folder's `main.jsonnet`. Workspace and Run name come from the trusted renderer, not from copied credentials.

Repeat with the selected folder's configuration and name. **Read that folder's README first:** View takes separately managed input data; watchdog observes an existing namespace; the full team has an explicit memory bootstrap.

## Parameters and secrets

**Routes are explicit; model names are optional.** Replace the sample Route references with ones authorised in your Workspace that serve the selected models. A model name never selects a Route. Keep the `model` values shown in each `config.example.jsonnet`, remove just the `model` field to use the same default, or supply another ID served by your Route. Keep the other fields, including `effort` where shown. The standalone chat uses `route` and `model` at the top level; the other agent examples use `models.<role>.route` and `models.<role>.model`. View needs neither.

Only installation decisions belong in configuration: names, model/Route references, image, repository and GitHub adapter references where used. Prompt text is beside the agent. Extra project instructions are supplied explicitly, not substituted through a global string-replacement mechanism.

The Git source of the templates (`source`) and the repository being worked on (`repository`) are different settings. GitHub consumer Template registrations are in [github-adapters](github-adapters/). No host-administration, physical-cluster or root-Workspace adapters are installed by these examples.

Keep credentials in the installation's Secrets. The native API helpers read only the current member's rotating tokenFile. `*.local.json` is ignored by Git; do not publish local connection details or keys.

## Scope and cleanup

The simple chat has narrow permissions. The development team and dispatcher deliberately preserve the trusted Workspace-administrator model of the original team. A shared Sandbox is not an OS isolation boundary: members share the host and can access one another's data and credentials.

Delete a test Run through `egregon run delete` / the template-runs MCP as its creator. Do not substitute a raw API Run deletion. Delete watchdog before a team installation that owns its namespace. Operator-managed View data and memory-host bootstrap have the lifecycle described in their folders.

These are working examples, not an additional workflow engine or a deployment framework. The workflow has no outbox/exactly-once or crash-recovery guarantee. Queue PROGRESS carries business results; FINAL only closes a subscription. See the workflow's replay/ACK instructions.

The original team behaviour was ported from `zefir01/ai-platform` at `eace10d0ad3d4b7df0b30d0d94e056bd177c8ae1`; the role model defaults and portable development chat instructions reflect `baa68eb13dc33ab7c131e14e3a635c227231c030`. The independent workflow uses `gpt-6.1-sol`, as in its example run.
