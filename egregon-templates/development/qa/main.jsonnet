local project = import '../../project.libsonnet';
local team = import '../team/agents.libsonnet';
local memory = import '../team/memory.libsonnet';

function(name, task_id, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name)
  local dispatcherID = memory.dispatcherID(dispatcher_namespace, dispatcher_name);
  local context = team.context(task_id, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name) + {
    memory: memory.context(team.namespace, task_id, dispatcherID),
  };
  team.actor(name,
             'qa',
             context,
             model=project.models.qa.model,
             route=project.models.qa.route,
             effort=project.models.qa.effort,
             prompts={
               '30-role.00-role': importstr '../team/prompts/qa.md',
               '30-role.20-chunks': importstr '../team/prompts/chunk-context.md',
               '30-role.30-reasoning-memory': importstr '../team/prompts/reasoning-memory.md',
             },
             assignment=assignment,
             task_id=task_id,
             dispatcher_id=dispatcherID,
             automatic_memory=memory.automaticSelector(team.namespace, task_id))
