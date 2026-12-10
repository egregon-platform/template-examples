local config = std.parseJson(std.extVar('config'));
local egregon = import '../lib/egregon.libsonnet';

local namespace = config.namespace;
{
  namespace:: namespace,
  peer(name, ns=namespace):: { namespace: ns, name: name },
  labels(task_id, role):: {
    'development.egregon.ai/task': task_id,
    'development.egregon.ai/role': role,
  },
  groupName(task_id):: task_id + '-team',
  sandboxName(task_id):: task_id + '-sandbox',

  context(task_id, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name)::
    local team = self;
    {
      task_id: task_id,
      repository: config.repository,
      base_branch: config.base_branch,
      github: config.github,
      sandbox: team.peer(team.sandboxName(task_id)),
      architect: team.peer(task_id + '-architect'),
      implementation_lead: team.peer(task_id + '-implementation-lead'),
      reviewer: team.peer(task_id + '-reviewer'),
      dispatcher: team.peer(dispatcher_name, dispatcher_namespace),
      creator: team.peer(creator_name, creator_namespace),
      task_group: team.peer(team.groupName(task_id)),
      architects_group: team.peer('architects'),
    },

}
