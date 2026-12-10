local project = import '../../project.libsonnet';
local k8s = import '../../../infra/argo/libs/k8s.libsonnet';
local egregon = import '../../libs/egregon.libsonnet';
local team = import '../team/agents.libsonnet';
local memory = import '../team/memory.libsonnet';
local settings = import '../../settings.libsonnet';

function(task_id, title, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name,
         sandbox_cpu_limit='500m', sandbox_memory_limit='256Mi')
  local dispatcherID = memory.dispatcherID(dispatcher_namespace, dispatcher_name);
  local context = team.context(task_id, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name) + {
    title: title,
    memory: memory.context(team.namespace, task_id, dispatcherID),
  };
  // The architect may follow its personal mental models, itself or with its team group: subscribe_mm (not the lifecycle verb subscribe) on exactly these two, and on no member
  // of the group, which needs none.
  local subscribeMM = egregon.grant(task_id + '-architect-subscribe-mm',
                                    team.namespace,
                                    egregon.principal(std.extVar('workspace'), team.namespace, task_id + '-architect'),
                                    [
                                      egregon.permission(['agents'], [task_id + '-architect'], ['subscribe_mm']),
                                      egregon.permission(['agentsgroups'], [team.groupName(task_id)], ['subscribe_mm']),
                                    ]);
  memory.task(team.namespace, task_id, dispatcherID) + [
    k8s.configMap(task_id + '-context', { 'context.json': std.manifestJson(context) }, namespace=team.namespace) {
      metadata+: {
        labels: { 'development.egregon.ai/task': task_id, 'development.egregon.ai/resource': 'task-context' },
        annotations: { 'egregon.ai/sync-wave': '-2' },
      },
    },
    egregon.agentsGroup(team.groupName(task_id),
                        team.namespace,
                        selectors={ team: { matchLabels: { 'development.egregon.ai/task': task_id } } },
                        wave=-2),
    subscribeMM[0],
    subscribeMM[1],
    // The root Run owns one Sandbox; all team members, including later child Runs, reference it.
    egregon.sandbox(team.sandboxName(task_id), team.namespace,
                     image=project.sandbox_image,
                     resources={
                       requests: { cpu: '100m', memory: '128Mi' },
                       limits: { cpu: sandbox_cpu_limit, memory: sandbox_memory_limit },
                     },
                     wave=1,
                     labels={ 'development.egregon.ai/task': task_id, 'development.egregon.ai/resource': 'team-sandbox' }),
  ] + team.actor(task_id + '-architect',
                 'architect',
                 context,
                 model=project.models.architect.model,
                 route=project.models.architect.route,
                 effort=project.models.architect.effort,
                 prompts={
                   '30-role.00-role': importstr '../team/prompts/architect.md',
                   '30-role.20-chunks': importstr '../team/prompts/chunk-context.md',
                   '30-role.30-reasoning-memory': importstr '../team/prompts/reasoning-memory.md',
                 },
                 assignment=assignment,
                 task_id=task_id,
                 dispatcher_id=dispatcherID,
                 automatic_memory=memory.automaticSelector(team.namespace, task_id)) +
  team.actor(task_id + '-implementation-lead',
             'implementation-lead',
             context,
             model=project.models.implementation_lead.model,
             route=project.models.implementation_lead.route,
             effort=project.models.implementation_lead.effort,
             prompts={
               '20-coder.00-coding': importstr '../team/prompts/coder.md',
               '30-role.00-role': importstr '../team/prompts/implementation-lead.md',
               '30-role.20-chunks': importstr '../team/prompts/chunk-context.md',
               '30-role.30-reasoning-memory': importstr '../team/prompts/reasoning-memory.md',
             },
             assignment=assignment,
             task_id=task_id,
             dispatcher_id=dispatcherID,
             automatic_memory=if settings.implementation_lead_automatic_memory then memory.automaticSelector(team.namespace, task_id) else null) +
  team.actor(task_id + '-reviewer',
             'reviewer',
             context,
             model=project.models.reviewer.model,
             route=project.models.reviewer.route,
             effort=project.models.reviewer.effort,
             prompts={
               '30-role.00-role': importstr '../team/prompts/reviewer.md',
               '30-role.30-reasoning-memory': importstr '../team/prompts/reasoning-memory.md',
             },
             assignment=assignment,
             task_id=task_id,
             dispatcher_id=dispatcherID,
             retain=false)
