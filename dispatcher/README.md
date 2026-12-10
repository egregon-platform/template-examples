# Dispatcher

`main.jsonnet` contains the dispatcher itself: its Sandbox, Agent, model/Route, prompt list, project context and explicit administrative grant. All of its prompt texts are in `prompts/`; the on-demand skills are in `skills/`; `native.py` is the small native-client helper mounted by the ConfigMap declared on the same page.

This is the existing persistent dispatcher role. It keeps its integration queue in its working directory, grants one slot for a target at a time, deduplicates the same task/revision and waits for a real outcome before granting the next slot. It coordinates integration; it does not silently perform a lead's merge.

Use this folder's `config.example.jsonnet` and the root registration/invoke procedure. The repository and base branch are work inputs, separate from `source`. The GitHub references point to adapters supplied by the operator.

`memory_namespace` explicitly connects this dispatcher to an existing development project's `default` bank and project projection. This example does not secretly install an entire memory subsystem. A task's full memory handoff supplies the precise filters and operation identities; a Git-only integration request needs no memory merge.

Try two prepared source branches targeting one disposable target branch. Submit both exact revisions, repeat the first request and report each real integration outcome. The dispatcher should keep one active grant, avoid a duplicate queue entry and eventually return to an empty queue. Do not use an important branch for this demonstration.

The original trusted Workspace-administrator model is preserved. Delete the example's Run through MCP after closing its queue and any requested memory operations.
