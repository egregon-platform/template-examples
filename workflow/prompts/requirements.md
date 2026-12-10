Check whether the request description clearly states a purpose and what is needed. Do not invent missing details.
Return exactly {"approved":true|false,"reason":"..."}, explaining acceptance or the concrete missing information.
Call: python3 /opt/request-workflow/steps.py submit --step requirements --task-id <actual task_id> --result result.json
