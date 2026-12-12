# Memory used by the full development team

This folder is a subsystem of the development example, not a dependency of the simple chat.

- `bank-and-policies.libsonnet` declares the bank, accepted Canon/Reality/chat policies and named projections. Route references are required; model names have defaults as shown in `../config.example.jsonnet`.
- `task.libsonnet` derives task tags, fork policies, working projections and the memory addresses supplied to task agents. It does not create the architect or workers.
- `install.libsonnet` composes those named memory declarations and registers their execution sources.
- `host.jsonnet` declares the shared, lazy `memory-workers` Sandbox with its Namespace lifetime owner.
- `chat-extraction/` and `task-extraction/` contain the actual extraction role texts. The common transport is in `memory-worker/`.
- `reflect-low/`, `reflect-helper/`, `reflect-researcher/`, `reflect-mm/` and `mm-keeper/` preserve the existing memory execution mechanisms and their role texts.

Memory policies own their processing queues. A queue launches a namespaced worker Run of the registered source. The worker receives an assigned operation and submits its result through the memory API. Closing a chunk, completing extraction and accepting a model are different operations; do not claim one from another's receipt.

The installed frontend-guidance projection is an empty reference corpus until the operator supplies its guides. Do not interpret it as a bundled reference library.

A shared Sandbox has separate member identities/directories, but a common OS. It is not isolation for mutually untrusted workers.
