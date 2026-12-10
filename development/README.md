# Development team

This is the existing Egregon development team, with its installation inputs separated from its roles. The setup creates a persistent chat and dispatcher, project memory, shared support workers and callable role Templates. A task's architect Template creates its architect, implementation lead and reviewer; the lead can then launch bounded implementers/researchers and the architect can launch QA. Task members share the task Sandbox but keep their own directories and identities.

Use the root installation instructions with `example=development`. Set the working `repository`, `base_branch`, GitHub adapters and each role's model/Route in your local config. This setup is intentionally Workspace-administrative. It does not install host/physical-cluster/root-Workspace connections.

## Start a task

Talk to the installed `chat`, or invoke `template/<namespace>/architect/invoke` from an Agent **in that namespace**. Read the installed `<namespace>/development-team-skills/template-launch` skill first. The complete approved assignment is the `assignment` string TLA, not a filename or a link. The required arguments are:

- `task_id`, `title`, `assignment`;
- `dispatcher_namespace`, `dispatcher_name`;
- `creator_namespace`, `creator_name` — the actual assigning Agent.

Optional `sandbox_cpu_limit` and `sandbox_memory_limit` set the task's shared Sandbox budget. Choose a budget suitable for the target repository. The original small defaults are not a promise that a large checkout/build fits.

The human User/Workspace and Events destination, when available, belong in the full assignment and are distinct from the creator Agent. Keep an explicit scope and acceptance outcome. Every task and child Run is launched through `invoke`, with the full sync policy, and deleted through the Run MCP by its responsible creator after work and memory handoff are complete.

## Where to change behaviour

`egregon-templates/development/team/prompts/` contains the existing roles. `init/prompts/github.md` describes the parameterised GitHub connection; `project.libsonnet` supplies installation addresses in inherited prompt text. `models` controls model/Route selection; the implementer-medium/high/xhigh Templates deliberately select their named effort level.

Project and task Canon/Reality remain separate. Memory sources are namespaced/prefixed for the installation, so they do not replace the author's live development memory. The optional frontend-reference projection starts empty: load your own authorised guidance rather than assuming that this repository contains a corpus.

## A small first task

Ask the chat to implement a small pure function on a temporary branch, verify a few representative inputs, obtain review and return the exact published revision. Explicitly say whether integration into the target branch is requested. This exercises actual task/worker ownership and handoff without requiring a deployment environment. Do not label a branch-only test as a production deployment.
