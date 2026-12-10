# Watchdog

Everything specific to this agent is in this folder:

- `main.jsonnet`: the ConfigMap containing the script/config/crontab, Sandbox mounts, exact observation grants, model/Route and Agent prompt.
- `watchdog.py`: deterministic observation of task Run ownership and member state, plus notification deduplication in the persistent working directory.
- `prompt.md`: the model's bounded diagnosis after a detector notification.
- `config.example.jsonnet`: the existing team namespace, name, threshold, cron, image and model/Route.

The script detects a quiet candidate, not a proven deadlock. The agent rechecks it, reads the relevant messages, distinguishes an external wait from a forgotten internal handoff and contacts the exact current implementation lead when action is justified. The script, not a model acknowledgement, owns deduplication.

Register and invoke this folder as described in the root README. Its namespace must already contain a development team. This Run does not own that namespace. The actor has observation/message permissions, not membership in the team's administrator group.

The scheduler is a Sandbox member-local Supercronic configuration, not an always-running model turn. A quiet but legitimately waiting team is not a reason to wake it. Inspect an actual detector episode to see the division between Python and model work.

Delete watchdog through MCP before deleting the team installation that owns its namespace.
