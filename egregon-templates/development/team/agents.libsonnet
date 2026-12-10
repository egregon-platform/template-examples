local project = import '../../project.libsonnet';
local egregon = import '../../libs/egregon.libsonnet';

local namespace = project.namespace;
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
      repository: project.repository, base_branch: project.base_branch, github: project.github,
      sandbox: team.peer(team.sandboxName(task_id)),
      architect: team.peer(task_id + '-architect'),
      implementation_lead: team.peer(task_id + '-implementation-lead'),
      reviewer: team.peer(task_id + '-reviewer'),
      dispatcher: team.peer(dispatcher_name, dispatcher_namespace),
      creator: team.peer(creator_name, creator_namespace),
      task_group: team.peer(team.groupName(task_id)),
      architects_group: team.peer('architects'),
    },

  // Every role has the same administrative capabilities through init's development-team Group grant.
  // All per-actor outputs are namespaced; role responsibilities are not IAM.
  actor(name,
        role,
        context,
        model,
        route,
        effort,
        prompts,
        assignment=null,
        task_id=null,
        dispatcher_id=null,
        automatic_memory=null,
        retain=true,
        complete_protection={ enabled: false })::
    local address = self.peer(name);
    local roleLabels = { 'development.egregon.ai/role': role, 'app.kubernetes.io/instance': name } +
                       (if task_id == null then { chat: 'true' } else self.labels(task_id, role) + {
                          ctx: task_id,
                          dispatcher: dispatcher_id,
                        });
    // The dispatcher keeps its own Sandbox. Task actors only reference the architect Run's Sandbox.
    (if task_id == null then [
      egregon.sandbox(name, namespace, image=project.sandbox_image, wave=1),
    ] else []) + egregon.agent(
        name,
        namespace,
        model=model,
        route=route,
        effort=effort,
        smart_compaction=true,
        sandbox_name=if task_id == null then name else self.sandboxName(task_id),
        default_bucket={ kind: 'ClusterBucket', name: 'files' },
        autostart=assignment != null,
        complete_protection=complete_protection,
        memory_selectors=automatic_memory,
        prompts={
          '10-common.00-platform': importstr 'prompts/common.md',
          '10-common.10-dsl': importstr '../chat/prompts/dsl.md',
          '10-common.20-context': importstr 'prompts/context.md',
          '40-development.00-cli': importstr '../init/prompts/cli.md',
          '40-development.10-github': importstr '../init/prompts/github.md',
          '40-development.20-project': std.manifestJson({ repository: project.repository, base_branch: project.base_branch, github: project.github }) + '\n' + project.project_instructions,
          '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name +
                           '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\n' +
                           'Your concrete Egregon deployment context follows. These are resource addresses and task settings.\n' +
                           std.manifestJson(context { 'self': address, role: role, workspace: std.extVar('workspace') }),
          [if assignment != null then '90-assignment']: 'Initial assignment supplied by your creator:\n\n' + assignment,
        } + prompts,
        retain=if retain then { banks: ['default'] } else null,
        wave=1,
        labels=roleLabels,
        annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': role + ' — ' + name },
      ),
}
