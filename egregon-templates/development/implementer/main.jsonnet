local project = import '../../project.libsonnet';
local egregon = import '../../libs/egregon.libsonnet';
local team = import '../team/agents.libsonnet';
local memory = import '../team/memory.libsonnet';

function(name, task_id, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name)
  local group = name + '-completion';
  local dispatcherID = memory.dispatcherID(dispatcher_namespace, dispatcher_name);
  local context = team.context(task_id, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name) + {
    memory: memory.context(team.namespace, task_id, dispatcherID),
  };
  [
    egregon.agentsGroup(group,
                        team.namespace,
                        selectors={ worker: { matchLabels: team.labels(task_id, 'implementer') + { 'app.kubernetes.io/instance': name } } },
                        wave=-2),
  ] + egregon.grant(group,
                    team.namespace,
                    egregon.principal(std.extVar('workspace'), creator_namespace, creator_name),
                    [egregon.permission(['agentsgroups'], [group], ['subscribe'])],
                    wave=-2) + [
    egregon.lifecycleSubscription(team.namespace + '.' + group,
                                  creator_namespace,
                                  subscriber={ name: creator_name },
                                  agents_group={ namespace: team.namespace, name: group },
                                  events=['completed'],
                                  wave=-1),
  ] + team.actor(name,
                 'implementer',
                 context,
                 model=project.models.implementer.model,
                 route=project.models.implementer.route,
                 effort=std.extVar('implementer_effort'),
                 prompts={ '30-role.10-lifecycle': importstr '../team/prompts/protected-worker.md', '20-coder.00-coding': importstr '../team/prompts/coder.md', '30-role.00-role': importstr '../team/prompts/implementer.md' },
                 assignment=assignment,
                 task_id=task_id,
                 dispatcher_id=dispatcherID,
                 retain=false,
                 complete_protection={ enabled: true })
