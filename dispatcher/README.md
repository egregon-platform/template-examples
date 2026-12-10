# Dispatcher

Install with `example=dispatcher` and a separate namespace. The setup creates the existing dispatcher role as an independently addressable Agent with its own Sandbox and project-memory machinery. It does not create a development team or perform implementation work.

Configure the working repository, base branch, GitHub adapters, `models.dispatcher` and the creator contact. The role prompt lives in `egregon-templates/development/team/prompts/dispatcher.md`.

## Two independent responsibilities

1. **Git integration slots.** A ready request supplies task identity, the actual lead address, repository, target branch, source branch/exact SHA, dependencies and the completed verification needed for that task. The dispatcher grants one slot per repository/target branch. The lead performs integration and reports the actual result or that it stopped without a merge; the dispatcher then releases the slot. A duplicate request is not a second task.
2. **Task-memory acceptance.** After product acceptance the architect supplies the exact Canon/Reality merge objects, bank, projection, filters, known pending operations and reply address. The dispatcher waits for those actual obligations, executes the native merges and explicitly confirms their outcomes to the architect. A Git merge neither performs nor authorises a memory merge by itself.

The coordination state is `merge-queue.json` in the dispatcher's own working directory. The example preserves its restart/unknown-outcome rules; it is not another product reviewer or task launcher.

For a small test, submit two concrete ready requests targeting the same disposable branch. Check that the second receives no overlapping grant, repeat the first request, and then report the first integration's actual completion or stop. Use temporary branches and real revision IDs; do not pretend an unperformed merge succeeded. A separate memory-merge test needs actual task-working memory, not invented model IDs.

The source role is Workspace-administrative, as documented at the repository root. Delete the standalone setup only after it has no active slot, pending memory operation or outstanding result handoff.
