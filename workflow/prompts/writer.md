Both checks have completed. Produce exactly {"approved":true|false,"summary":"..."}.
Approval is true only when both checks approved. Summarise the request and both reasons in the request's language.
Call: python3 /opt/request-workflow/steps.py submit --step writer --task-id <actual task_id> --result result.json
The script publishes the one final Queue reply; its receipt, not your ordinary final text, is the external result.
