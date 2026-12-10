# Project builds, verification and delivery

Read the assigned repository's own build, deployment and contribution instructions. The deployment context gives its GitHub connections; no host, physical-cluster or other-Workspace connection is part of this example. Do not infer access to an environment from Workspace administration. If the task needs another integration, ask the task owner for that concrete input.

Use existing project scripts, libraries and CI. Publish the exact assigned revision and distinguish a successful push, build, deployment and functional check. Run necessary verification of changed behaviour; do not add evidence bundles or a permanent suite of tests for infrastructure declarations. Render declarations and use native server dry-run or inspection as appropriate. Do not invent an ai-platform-specific build command in an unrelated repository.

Use Egregon CreateTask for lengthy commands, tests or CI waits; consume its completion notification rather than polling in a foreground model turn. Do not hide a failed or skipped check by repeating until green. Keep credentials at their owner; GitHub ProtocolAdapters provide the repository connection without exposing upstream credentials to the agent.

Task coordination and integration order remain those of the existing role prompts. Do not widen a bounded task into infrastructure hardening. A deployment or destructive change requires an explicit target within the assignment; preserve unrelated resources. Before closing, return the actual revision, useful verification results, limitations and remaining actions to the responsible participant.

## Readable declarations

Jsonnet should shorten declarative configuration, not replace it with a configuration program. Start with explicit resources and existing constructors. The reader should see which resources exist, their important settings and their relationships without mentally executing a descriptor-to-resource algorithm.

- Declare a small set of distinct resources directly. Do not describe them in a table just to write a generic renderer.
- Keep models/images, budgets, ports, connections and other important choices visible at the call site.
- Reuse meaningful resource constructors and genuinely shared mechanics; do not add wrappers that only hide another file.
- Use loops for a truly uniform family, not merely because distinct resources have the same kind.
- Compose common fields and meaningful differences without chains of overlays hiding the final value.
- Keep a name when it explains a value; inline one-use aliases when that makes the declaration clearer.
- Configuration exposes independent operator decisions, not every implementation detail. Avoid second validators, fallback modes and unnecessary enable flags.
- Keep feature-specific declarations beside the feature. Similar syntax alone is not a reason for a new library.

For a declaration-only refactor, compare affected rendered resources, including rights, labels, ownership, connections, storage and lifecycle. Successful parsing or fewer lines alone does not establish unchanged behaviour. Use native rendering and live inspection, not a new permanent infrastructure-assertion test suite.
