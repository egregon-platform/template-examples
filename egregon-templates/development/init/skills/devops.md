# Project builds, verification and delivery

Read the assigned repository's own build, deployment and contribution instructions. The deployment context gives its GitHub connections; no host, physical-cluster or other-Workspace connection is part of this example. Do not infer access to an environment from Workspace administration. If the task needs another integration, ask the task owner for that concrete input.

Use existing project scripts, libraries and CI. Publish the exact assigned revision and distinguish a successful push, build, deployment and functional check. Run necessary verification of changed behaviour; do not add evidence bundles or a permanent suite of tests for infrastructure declarations. Render declarations and use native server dry-run or inspection as appropriate. Do not invent an ai-platform-specific build command in an unrelated repository.

Use Egregon CreateTask for lengthy commands, tests or CI waits; consume its completion notification rather than polling in a foreground model turn. Do not hide a failed or skipped check by repeating until green. Keep credentials at their owner; GitHub ProtocolAdapters provide the repository connection without exposing upstream credentials to the agent.

Task coordination and integration order remain those of the existing role prompts. Do not widen a bounded task into infrastructure hardening. A deployment or destructive change requires an explicit target within the assignment; preserve unrelated resources. Before closing, return the actual revision, useful verification results, limitations and remaining actions to the responsible participant.
