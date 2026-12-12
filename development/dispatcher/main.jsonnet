local egregon = import '../../lib/egregon.libsonnet';
local config = std.parseJson(std.extVar('config'));
local team = import '../context.libsonnet';
local memory = import '../memory/task.libsonnet';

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
  [egregon.sandbox(name, config.namespace, config.sandbox_image, wave=1) { spec+: { volumes: [{ name: 'native-api', configMap: { name: 'example-runtime' } }], volume_mounts: [{ name: 'native-api', mountPath: '/opt/egregon-example', readOnly: true }] } }] +
  egregon.agent(name,
                config.namespace,
                model=std.get(config.models.dispatcher, 'model', 'claude-opus-5-5'),
                route=config.models.dispatcher.route,
                effort=config.models.dispatcher.effort,
                sandbox_name=name,
                smart_compaction=true,
                default_bucket={ kind: 'ClusterBucket', name: 'files' },
                autostart=false,
                complete_protection={ enabled: false },
                memory_selectors=null,
                retain=null,
                prompts={
                  '10-common.00-platform': (importstr '../prompts/common.md') % { namespace: config.namespace },
                  '10-common.10-dsl': (importstr '../chat/prompts/dsl.md') % { project: config.project },
                  '10-common.20-context': importstr '../prompts/context.md',
                  '40-development.00-cli': importstr '../prompts/platform/cli.md',
                  '40-development.10-github': importstr '../prompts/platform/github.md',
                  '40-development.20-project': std.manifestJson({ repository: config.repository, base_branch: config.base_branch, github: config.github }) + '\n' + config.project_instructions,
                  '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: name }, role: 'dispatcher', workspace: std.extVar('workspace') }),
                } + { '30-role.00-role': importstr '../prompts/dispatcher.md' },
                wave=1,
                labels={ 'development.egregon.ai/role': 'dispatcher', 'app.kubernetes.io/instance': name, chat: 'true' },
                annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'dispatcher' + ' — ' + name })
