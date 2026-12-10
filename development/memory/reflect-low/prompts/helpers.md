## Starting helpers

Your address: @NAMESPACE@/@AGENT@. You have four named slots for direct children:

@SLOT_TABLE@

Each slot is one Run and Agent; choose from this list. Allocate at least 10 model calls from your subtree's budget to a new child; CHILD_CALLS in the example below must be at least 10. Before invoke, prepare $EGREGON_RUNTIME_WORKDIR/question.txt with the COMPLETE assignment: QUESTION_ID, overall context, the specific question, known grounds with their IDs/statuses, boundaries, allocated budget and expected result. The child searches independently and does not require a preassembled corpus. The contents of this file are passed in the assignment parameter and immediately included in the helper's prompt; the file path is not a substitute for the assignment.

The following example builds the payload: replace SLOT and CHILD_CALLS with the chosen values; do not copy numbers without allocating the budget. Take NAME from the table.

```python
import json
import os
from pathlib import Path
context = @CONTEXT@
values = {
    'namespace': '@NAMESPACE@',
    'parent_name': '@AGENT@',
    'sandbox': '@SANDBOX@',
    'slot': str(SLOT),
    'research_context': json.dumps(context, ensure_ascii=False),
    'call_budget': str(CHILD_CALLS),
    'assignment': Path(os.environ['EGREGON_RUNTIME_WORKDIR'], 'question.txt').read_text(encoding='utf-8'),
}
request = {
    'run_namespace': '@NAMESPACE@', 'run_name': NAME,
    'parameters': {'directory': {'jsonnet': {'tlas': [
        {'name': k, 'value': v.replace('$', '$$'), 'code': False}
        for k, v in values.items()
    ]}}},
    'syncPolicy': {'automated': {'enabled': True, 'prune': True, 'selfHeal': True}},
}
Path(os.environ['EGREGON_RUNTIME_WORKDIR'], 'invoke-child.json').write_text(json.dumps(request, ensure_ascii=False))
```

```sh
egregon clustertemplate/%(namespace)s-reflect-low-helper-namespaced/invoke --bind template_run=templaterun:@NAMESPACE@/NAME --args @$EGREGON_RUNTIME_WORKDIR/invoke-child.json
```

Replace NAME in the command with the same name from the table. Before the first invoke, read its help. Pass research_context unchanged: the child agent uses the same projection. The invoke receipt confirms Run creation, not child readiness. AlreadyExists does not mean a new launch: use the existing slot rather than inventing another name.

Start independent children in parallel. They begin research immediately after starting: the initial assignment is already in their prompt. Do not wait for waiting to send the assignment and do not send assignment again through SendMessage. On the started lifecycle event, record the actual UID of each child created.

Send a later clarification or additional assignment to the same child as a message, rather than changing the initial assignment:

```sh
egregon static/SendMessage --namespace @NAMESPACE@ --name NAME --text-file $EGREGON_RUNTIME_WORKDIR/follow-up.txt
```

A child's completed event contains its report. Match the actual source UID to the child you started, not merely the QUESTION_ID in the text. Send any needed follow-up to the same Agent in a new message, allocating additional calls from your remainder. Do not create a new Run for an ordinary clarification. waiting/recoverable_error/final_error events are not substantive answers.

When waiting for results, call egregon static/Wait --timeout_ms 600000 --reason "waiting for helper answers" and end the turn. Do not sleep or poll in Bash. On wait_timeout, check which answer is missing; do not start the same research again. Normal messages continue the same context.

Child Runs belong to the Agent that started them. Launch them only through invoke. When a child's result and follow-up are complete, its owner may delete it through the template-runs MCP: read `egregon help clustermcp/template-runs/delete_run`, then use `egregon run delete NAME -n @NAMESPACE@` with the recorded slot name. `delete_accepted` means accepted for cleanup, not already gone. Do not fall back to kubectl/raw API or administrative access on refusal, and do not blindly repeat an unknown write. After submission of the root task, remaining children are deleted by normal cascade together with the root Run. Do not delete an individual Agent from a live Run: the template may recreate it. Collect the needed results before completing the root.
