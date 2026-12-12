local egregon = import '../../lib/egregon.libsonnet';
local config = std.parseJson(std.extVar('config'));
local team = import '../context.libsonnet';
local memory = import '../memory/task.libsonnet';

function(name, task_id, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name)
  local dispatcherID = memory.dispatcherID(dispatcher_namespace, dispatcher_name);
  local context = team.context(task_id, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name) + {
    memory: memory.context(team.namespace, task_id, dispatcherID),
  };
  egregon.agent(name,
                config.namespace,
                model=std.get(config.models.qa, 'model', 'gpt-6.1-sol'),
                route=config.models.qa.route,
                effort=config.models.qa.effort,
                sandbox_name=task_id + '-sandbox',
                smart_compaction=true,
                default_bucket={ kind: 'ClusterBucket', name: 'files' },
                autostart=true,
                complete_protection={ enabled: false },
                memory_selectors=memory.automaticSelector(team.namespace, task_id),
                retain={ banks: ['default'] },
                prompts={
                  '10-common.00-platform': (importstr '../prompts/common.md') % { namespace: config.namespace },
                  '10-common.10-dsl': (importstr '../chat/prompts/dsl.md') % { project: config.project },
                  '10-common.20-context': importstr '../prompts/context.md',
                  '40-development.00-cli': importstr '../prompts/platform/cli.md',
                  '40-development.10-github': importstr '../prompts/platform/github.md',
                  '40-development.20-project': std.manifestJson({ repository: config.repository, base_branch: config.base_branch, github: config.github }) + '\n' + config.project_instructions,
                  '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: name }, role: 'qa', workspace: std.extVar('workspace') }),
                  '90-assignment': 'Initial assignment supplied by your creator:\n\n' + assignment,
                } + {
                  '30-role.00-role': importstr '../prompts/qa.md',
                  '30-role.20-chunks': importstr '../prompts/chunk-context.md',
                  '30-role.30-reasoning-memory': (importstr '../prompts/reasoning-memory.md') % { namespace: config.namespace, project: config.project },
                },
                wave=1,
                labels={ 'development.egregon.ai/role': 'qa', 'app.kubernetes.io/instance': name, 'development.egregon.ai/task': task_id, ctx: task_id, dispatcher: dispatcherID },
                annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'qa' + ' — ' + name })
