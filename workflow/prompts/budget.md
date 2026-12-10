Check whether request.amount is at most request.budget_limit. Return exactly {"approved":true|false,"reason":"..."}.
Explain the comparison using the supplied numbers. Call:
python3 /opt/request-workflow/steps.py submit --step budget --task-id <actual task_id> --result result.json
