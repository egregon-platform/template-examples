local egregon = import '../../libs/egregon.libsonnet';
local project = import '../../project.libsonnet';
local label = { type: 'string', minLength: 1, maxLength: 63, pattern: '^[a-z0-9]([-a-z0-9]*[a-z0-9])?$' };
local text = { type: 'string', minLength: 1 };
local peers = { dispatcher_namespace: label, dispatcher_name: text, creator_namespace: label, creator_name: text };
local task = { task_id: label { maxLength: 40 }, assignment: text };
local workers = peers + task + { name: label };
local extVars = [{ name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false }];
local template(name, path, schema, extra=[]) = egregon.template(name, project.namespace,
  path='egregon-templates/development/' + path, repository_secret_name=null,
  parameters_schema=schema, ext_vars=extVars + extra,
  annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Development — ' + name });
[
  template('architect', 'architect', egregon.parameters(peers + task + {
    title: text,
    sandbox_cpu_limit: text,
    sandbox_memory_limit: text,
  }, optional=['sandbox_cpu_limit', 'sandbox_memory_limit'])),
  template('dispatcher', 'dispatcher', egregon.parameters({ name: label, creator_namespace: label, creator_name: text })),
  template('researcher', 'researcher', egregon.parameters(workers)),
  template('qa', 'qa', egregon.parameters(workers)),
  template('chat', 'chat', egregon.parameters({ name: label, namespace: label, sandbox: label }, required=false)),
] + [
  template('implementer-' + effort, 'implementer', egregon.parameters(workers),
    [{ name: 'implementer_effort', value: effort, code: false }])
  for effort in ['medium', 'high', 'xhigh']
]
