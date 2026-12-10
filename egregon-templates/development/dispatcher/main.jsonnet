local project = import '../../project.libsonnet';
local team = import '../team/agents.libsonnet';
local memory = import '../team/memory.libsonnet';

function(name, creator_namespace, creator_name)
  local context = {
    creator: team.peer(creator_name, creator_namespace),
    dispatcher: team.peer(name),
    dispatcher_id: memory.dispatcherID(team.namespace, name),
    memory: {
      bank: team.peer('default'),
      explicit_projection: team.peer('default-project-memory'),
      modern_web_guidance_projection: team.peer('default-modern-web-guidance'),
      acceptance_projection: team.peer('default-project-memory'),
    },
  };
  team.actor(name,
             'dispatcher',
             context,
             model=project.models.dispatcher.model,
             route=project.models.dispatcher.route,
             effort=project.models.dispatcher.effort,
             retain=false,
             prompts={ '30-role.00-role': importstr '../team/prompts/dispatcher.md' })
