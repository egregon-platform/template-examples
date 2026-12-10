# Watchdog

This is the existing team watchdog, installed separately from the team it observes. Set `namespace` to an **existing** development-team namespace, `models.watchdog` to your model/Route, and the public native API/image inputs. Optional `watchdog_name`, `idle_seconds` and `schedule` default to `watchdog`, 300 seconds and `* * * * *`.

Register with `example=watchdog` and invoke its setup as described at the repository root. This setup deliberately does not own the team's namespace, shared runtime ConfigMap or administrative group. It grants the observer its own entry/read/message/transcript rights.

## How it works

- A Python detector runs through the Sandbox's member-local Supercronic, without spending a model call on each tick.
- It follows actual Agent/TemplateRun ownership from an architect Run and checks the existing team role labels. It is not a generic monitor of arbitrary unlabeled agents.
- An episode requires all members to be observably idle, with no waiting turn and all background sources available and zero. Unknown is not idle.
- The script keeps a durable fingerprint keyed by the root Run/member lifetimes. It sends one notification for unchanged state; the model does not have to remember an acknowledgement.
- The model rechecks the candidate, compares both sides of relevant handoffs and either identifies a concrete legitimate pause or sends one actionable message to the actual implementation lead. It does not take over implementation, restart agents or add acceptance gates.

Sources: `egregon-templates/development/watchdog/watchdog.py` and `prompt.md`. Its script/config/crontab are read-only template inputs. Do not copy crontabs from a model turn, delete dedup state to force another notification, or turn the watchdog into a polling model loop.

Useful read-only commands in the watchdog's own runtime:

```sh
python3 /opt/egregon-watchdog/watchdog.py --check
python3 /opt/egregon-watchdog/watchdog.py --inspect-team <actual-root-Run-UID>
```

For a live check, use a test team's real work and handoffs. A completed creator handoff or an agreed pause should not cause escalation merely because all agents are Idle. Native receipt acceptance is not proof that the lead read a notification. Retire the observer through the Run MCP; its state belongs to its own Sandbox/PVC, not to the observed team.
