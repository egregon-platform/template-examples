local egregon = import '../../egregon-templates/libs/egregon.libsonnet';
local k8s = import '../../infra/argo/libs/k8s.libsonnet';
local project = import '../../egregon-templates/project.libsonnet';
local prefix = 'wf-' + std.substr(std.sha256(std.extVar('app_name')), 0, 12);
local roles = ['intake', 'budget', 'requirements', 'writer'];
local agents = { [role]: prefix + '-' + role for role in roles };
local principals = { [role]: egregon.principal(project.workspace, project.namespace, agents[role]) for role in roles };
local common = |||
  You execute one step of a small request-review workflow. Work from the actual input message and accepted ConfigMap state.
  The mounted Python script is the owner of validation, transitions and next-step messages. Do not change its source,
  write workflow state directly, send the next step yourself, or reply to the Queue directly.
  Use `python3 /opt/request-workflow/steps.py show` to inspect accepted state after intake has run.
  Prepare the specified JSON result in your own working directory and submit it through the script.
  A validation refusal means correct your result; `already_accepted` means stop without resending.
  For an unavailable or unknown delivery, report the actual error rather than issuing an automatic fresh send.
  After a successful submission, end your turn normally. Do not wait or start a polling loop.
|||;
local prompts = {
  intake: |||
    You are intake. Read the Queue input and its exact task_id and Queue MCP identity (namespace/name/uid).
    Classify the request and produce {"category":"equipment"|"software"|"other","summary":"..."}.
    Copy the queue context into input.json with exactly {"task_id":"...","queue_mcp":{"kind":"Mcp","namespace":"...","name":"...","uid":"..."},"payload":{...}}.
    The payload is the original request: title, description, amount and budget_limit. Preserve it without inventing values.
    Call: python3 /opt/request-workflow/steps.py start --input input.json --result result.json
  |||,
  budget: |||
    Check whether request.amount is at most request.budget_limit. Return exactly {"approved":true|false,"reason":"..."}.
    Explain the comparison using the supplied numbers. Call:
    python3 /opt/request-workflow/steps.py submit --step budget --task-id <actual task_id> --result result.json
  |||,
  requirements: |||
    Check whether the request description clearly states a purpose and what is needed. Do not invent missing details.
    Return exactly {"approved":true|false,"reason":"..."}, explaining acceptance or the concrete missing information.
    Call: python3 /opt/request-workflow/steps.py submit --step requirements --task-id <actual task_id> --result result.json
  |||,
  writer: |||
    Both checks have completed. Produce exactly {"approved":true|false,"summary":"..."}.
    Approval is true only when both checks approved. Summarise the request and both reasons in the request's language.
    Call: python3 /opt/request-workflow/steps.py submit --step writer --task-id <actual task_id> --result result.json
    The script publishes the one final Queue reply; its receipt, not your ordinary final text, is the external result.
  |||,
};
[
  k8s.configMap(prefix + '-scripts', {
    'steps.py': importstr '../steps.py',
    'config.json': std.manifestJson({
      namespace: project.namespace, run_name: prefix,
      state_name: prefix + '-state', agents: agents, principals: principals,
    }),
  }, namespace=project.namespace, annotations={ 'egregon.ai/sync-wave': '-2' }),
  egregon.sandbox(prefix, project.namespace, project.sandbox_image,
    resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '1', memory: '1Gi' } }) {
    spec+: {
      volumes+: [{ name: 'workflow-scripts', configMap: { name: prefix + '-scripts' } }],
      volume_mounts+: [{ name: 'workflow-scripts', mountPath: '/opt/request-workflow', readOnly: true }],
    },
  },
] + std.flattenArrays([
  egregon.grant(agents[role] + '-state', project.namespace, principals[role], [
    { apiGroups: [''], resources: ['configmaps'], resourceNames: [prefix + '-state'], verbs: ['get', 'update'] },
    { apiGroups: ['egregon.ai'], resources: ['agents'], resourceNames: std.objectValues(agents), verbs: ['get', 'message'] },
    // The only MCP service in this dedicated example namespace is its Queue.
    { apiGroups: ['egregon.ai'], resources: ['mcps'], verbs: ['get', 'reply'] },
  ] + (if role == 'intake' then [{ apiGroups: [''], resources: ['configmaps'], verbs: ['create'] }] else [])) +
  egregon.agent(agents[role], project.namespace,
    model=project.models.workflow.model, route=project.models.workflow.route, effort=project.models.workflow.effort,
    sandbox_name=prefix, autostart=false, complete_protection={ enabled: false }, automatic_memory_enabled=false,
    prompts={ '10-workflow': common, '20-step': prompts[role] },
    labels={ 'examples.egregon.ai/workflow': prefix, [if role == 'intake' then 'queue-input']: 'request-workflow' },
    annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Workflow — ' + role })
  for role in roles
])
