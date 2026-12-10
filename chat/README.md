# Chat: the smallest agent example

Read `main.jsonnet` from top to bottom:

1. **Namespace** provides the installation scope.
2. **chat-skills ConfigMap** contains `skills/answer-checklist.md`. The `egregon.ai/skill` annotation makes it discoverable; it is not automatically injected into the prompt.
3. **AgentsGroup + grants** give this agent Workspace entry and permission to read that skill. They do not grant administrator access.
4. **Sandbox** runs tools and keeps the working directory.
5. **Agent** names its model, Route and Sandbox and lists all example-specific prompt parts. `prompts/chat.md` defines its role; `instructions` is an explicit operator-provided prompt; the third part tells it how to read the skill.

The platform constructor stores the named prompt parts in a private ConfigMap and attaches the required label selector to the Agent. Its source is `../lib/egregon.libsonnet`; there is no imported chat implementation.

## Try it

Follow the root README's registration/invoke commands with `chat/config.example.jsonnet`. Open the resulting `chat` Agent. Ask it to prepare a structured answer: it should read `answer-checklist` through the skills MCP.

A two-turn example:

- “We are choosing a Russian project name containing exactly two words. ‘Тихая гавань’ is a proposal, not an accepted name.”
- “Which constraints are agreed? Has that name been accepted? Suggest two alternatives.”

It should preserve the constraints without treating a proposal as your decision.

This example does **not** install long-term memory, team templates, GitHub adapters or project administration. Conversation context still exists. The full development coordinator, including its memory mechanisms, is explicitly declared in `../development/`.

Delete the owning Run through the template-runs MCP when finished.
