# Chat with versioned prompts

Install with `example=chat` using the root instructions and a separate namespace. This creates an interactive `chat`, its Sandbox, ConfigMap prompt parts and explicit project/chat memory. It does **not** start a development task or a dispatcher. The chat preserves the source example's Workspace-administrative scope; install it only where that is intended.

Choose `models.chat.model`, `models.chat.route` and `models.chat.effort` in the installation config. The prompt sources are in `egregon-templates/development/chat/prompts/`, with shared memory/compaction instructions in the adjacent team/library directories. `project_instructions` adds your project-specific context; repository and GitHub adapter references are configuration, not hardcoded installation addresses.

The Agent reads prompt ConfigMaps selected by `spec.prompts_selectors`. Edit and publish the owning source, then let the setup Run successfully sync that revision. Do not edit a generated live ConfigMap and expect GitOps to keep the edit. The native runtime supplies the current identity and per-member working directory.

Try a short dialogue that requires remembering a user constraint and distinguishing a proposal from a decision. A plain final answer, a saved publication and a persistent panel are different mechanisms; the included A2UI skill describes the latter two when needed. Explicit memory requests bind the installed projection, and automatic memory injection remains off as in the source chat.

Development-task launching is available when the required role Templates and dispatcher are installed in the chat's namespace. This standalone setup is not a claim that an uninstalled team exists. Its normal conversation and memory do not require a team task.

Delete the setup through the Run MCP after dependent work and memory processing finish. The temporary example namespace is owned by that setup.
