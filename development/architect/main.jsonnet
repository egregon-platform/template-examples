local config = std.parseJson(std.extVar('config'));
local k8s = import '../../lib/k8s.libsonnet';
local egregon = import '../../lib/egregon.libsonnet';
local team = import '../context.libsonnet';
local memory = import '../memory/task.libsonnet';
local settings = import '../../lib/memory-defaults.libsonnet';

function(task_id,
         title,
         assignment,
         dispatcher_namespace,
         dispatcher_name,
         creator_namespace,
         creator_name,
         sandbox_cpu_limit='500m',
         sandbox_memory_limit='256Mi')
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
    egregon.sandbox(team.sandboxName(task_id), team.namespace, image=config.sandbox_image, resources={
      requests: { cpu: '100m', memory: '128Mi' },
      limits: { cpu: sandbox_cpu_limit, memory: sandbox_memory_limit },
    }, wave=1, labels={ 'development.egregon.ai/task': task_id, 'development.egregon.ai/resource': 'team-sandbox' }) { spec+: { volumes: [{ name: 'native-api', configMap: { name: 'example-runtime' } }], volume_mounts: [{ name: 'native-api', mountPath: '/opt/egregon-example', readOnly: true }] } },
  ] + egregon.agent(task_id + '-architect',
                    config.namespace,
                    model=std.get(config.models.architect, 'model', 'gpt-6.3-astra'),
                    route=config.models.architect.route,
                    effort=config.models.architect.effort,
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
                      '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: task_id + '-architect' }, role: 'architect', workspace: std.extVar('workspace') }),
                      '90-assignment': 'Initial assignment supplied by your creator:\n\n' + assignment,
                    } + {
                      '30-role.00-role': (importstr '../prompts/architect.md') % { namespace: config.namespace },
                      '30-role.20-chunks': importstr '../prompts/chunk-context.md',
                      '30-role.30-reasoning-memory': (importstr '../prompts/reasoning-memory.md') % { namespace: config.namespace, project: config.project },
                    },
                    wave=1,
                    labels={ 'development.egregon.ai/role': 'architect', 'app.kubernetes.io/instance': task_id + '-architect', 'development.egregon.ai/task': task_id, ctx: task_id, dispatcher: dispatcherID },
                    annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'architect' + ' — ' + task_id + '-architect' }) +
  egregon.agent(task_id + '-implementation-lead',
                config.namespace,
                model=std.get(config.models.implementation_lead, 'model', 'claude-opus-5-5'),
                route=config.models.implementation_lead.route,
                effort=config.models.implementation_lead.effort,
                sandbox_name=task_id + '-sandbox',
                smart_compaction=true,
                default_bucket={ kind: 'ClusterBucket', name: 'files' },
                autostart=true,
                complete_protection={ enabled: false },
                memory_selectors=if settings.implementation_lead_automatic_memory then memory.automaticSelector(team.namespace, task_id) else null,
                retain={ banks: ['default'] },
                prompts={
                  '10-common.00-platform': (importstr '../prompts/common.md') % { namespace: config.namespace },
                  '10-common.10-dsl': (importstr '../chat/prompts/dsl.md') % { project: config.project },
                  '10-common.20-context': importstr '../prompts/context.md',
                  '40-development.00-cli': importstr '../prompts/platform/cli.md',
                  '40-development.10-github': importstr '../prompts/platform/github.md',
                  '40-development.20-project': std.manifestJson({ repository: config.repository, base_branch: config.base_branch, github: config.github }) + '\n' + config.project_instructions,
                  '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: task_id + '-implementation-lead' }, role: 'implementation-lead', workspace: std.extVar('workspace') }),
                  '90-assignment': 'Initial assignment supplied by your creator:\n\n' + assignment,
                } + {
                  '20-coder.00-coding': importstr '../prompts/coder.md',
                  '30-role.00-role': importstr '../prompts/implementation-lead.md',
                  '30-role.20-chunks': importstr '../prompts/chunk-context.md',
                  '30-role.30-reasoning-memory': (importstr '../prompts/reasoning-memory.md') % { namespace: config.namespace, project: config.project },
                },
                wave=1,
                labels={ 'development.egregon.ai/role': 'implementation-lead', 'app.kubernetes.io/instance': task_id + '-implementation-lead', 'development.egregon.ai/task': task_id, ctx: task_id, dispatcher: dispatcherID },
                annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'implementation-lead' + ' — ' + task_id + '-implementation-lead' }) +
  egregon.agent(task_id + '-reviewer',
                config.namespace,
                model=std.get(config.models.reviewer, 'model', 'claude-fable-5-2'),
                route=config.models.reviewer.route,
                effort=config.models.reviewer.effort,
                sandbox_name=task_id + '-sandbox',
                smart_compaction=true,
                default_bucket={ kind: 'ClusterBucket', name: 'files' },
                autostart=true,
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
                  '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: task_id + '-reviewer' }, role: 'reviewer', workspace: std.extVar('workspace') }),
                  '90-assignment': 'Initial assignment supplied by your creator:\n\n' + assignment,
                } + {
                  '30-role.00-role': importstr '../prompts/reviewer.md',
                  '30-role.30-reasoning-memory': (importstr '../prompts/reasoning-memory.md') % { namespace: config.namespace, project: config.project },
                },
                wave=1,
                labels={ 'development.egregon.ai/role': 'reviewer', 'app.kubernetes.io/instance': task_id + '-reviewer', 'development.egregon.ai/task': task_id, ctx: task_id, dispatcher: dispatcherID },
                annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'reviewer' + ' — ' + task_id + '-reviewer' })
