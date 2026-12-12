local egregon = import '../lib/egregon.libsonnet';
local k8s = import '../lib/k8s.libsonnet';
local config = std.parseJson(std.extVar('config'));
local workspace = std.extVar('workspace');
local team = import 'context.libsonnet';
local memory = import 'memory/task.libsonnet';
local label = { type: 'string', minLength: 1, maxLength: 63, pattern: '^[a-z0-9]([-a-z0-9]*[a-z0-9])?$' };
local text = { type: 'string', minLength: 1 };
local peers = { dispatcher_namespace: label, dispatcher_name: text, creator_namespace: label, creator_name: text };
local task = { task_id: label { maxLength: 40 }, assignment: text };
local workers = peers + task + { name: label };
local extVars = [{ name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false }];

[
  { apiVersion: 'v1', kind: 'Namespace', metadata: { name: config.namespace, annotations: { 'egregon.ai/sync-wave': '-4' } } },
  k8s.configMap('example-runtime', {
    'native.py': importstr 'native.py',
    'connection.json': std.manifestJson({ server: config.native_api.server + '/clusters/' + workspace, namespace: config.namespace }),
    'ca.crt': config.native_api.ca,
  }, namespace=config.namespace, annotations={ 'egregon.ai/sync-wave': '-2' }),
  egregon.agentsGroup('example-agents',
                      config.namespace,
                      selectors={ members: { matchLabels: { 'examples.egregon.ai/install': config.namespace } } },
                      wave=-2),
] + egregon.grant(config.namespace + '-entry',
                  null,
                  egregon.nativeGroupName(workspace, config.namespace, 'example-agents'),
                  [{ nonResourceURLs: ['/'], verbs: ['access'] }],
                  principal_kind='Group') +
[
  // This is the existing trusted development-team administrative model, not a security boundary between roles.
  egregon.agentsGroup('example-administrators',
                      config.namespace,
                      selectors={ members: { matchExpressions: [{
                        key: 'development.egregon.ai/role',
                        operator: 'In',
                        values: ['chat', 'dispatcher', 'architect', 'implementation-lead', 'reviewer', 'implementer', 'researcher', 'qa'],
                      }] } },
                      wave=-2),
] + egregon.grant(config.namespace + '-admin',
                  null,
                  egregon.nativeGroupName(workspace, config.namespace, 'example-administrators'),
                  [
                    { apiGroups: ['*'], resources: ['*'], verbs: ['*'] },
                    { nonResourceURLs: ['*'], verbs: ['*'] },
                  ],
                  principal_kind='Group') +
[
  k8s.configMap('development-skills', {
    devops: importstr 'skills/devops.md',
    'template-launch': (importstr 'skills/template-launch.md') % { namespace: config.namespace },
    'modern-web-guidance': (importstr 'skills/modern-web-guidance.md') % { namespace: config.namespace },
  }, namespace=config.namespace, annotations={ 'egregon.ai/skill': 'true', 'egregon.ai/sync-wave': '-2' }),
  k8s.configMap('development-team-skills', {
    'template-launch': (importstr 'skills/team-template-launch.md') % { namespace: config.namespace },
  }, namespace=config.namespace, annotations={ 'egregon.ai/skill': 'true', 'egregon.ai/sync-wave': '-2' }),
  k8s.configMap('example-echo-a2ui', { 'echo-a2ui': importstr 'skills/echo-a2ui.md' }, namespace=config.namespace, annotations={ 'egregon.ai/skill': 'true' }),
  k8s.configMap('example-view-authoring', { 'view-authoring': importstr 'skills/view-authoring.md' }, namespace=config.namespace, annotations={ 'egregon.ai/skill': 'true' }),
] +
[
  k8s.configMap('example-project-prompts', {
    '00-cli': importstr 'prompts/platform/cli.md',
    '10-github': importstr 'prompts/platform/github.md',
    '20-project': 'Project settings (public configuration, not credentials):\n' + std.manifestJson({ namespace: config.namespace, repository: config.repository, base_branch: config.base_branch, github: config.github }) + '\n\n' + config.project_instructions,
  }, namespace=config.namespace, annotations={ 'egregon.ai/sync-wave': '-2' }) {
    metadata+: { labels: { 'egregon.ai/prompts-for': 'development-shared' } },
  },
  egregon.sandbox('chats',
                  config.namespace,
                  config.sandbox_image,
                  wave=1,
                  resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '2', memory: '3Gi' } }) { spec+: { volumes: [{ name: 'native-api', configMap: { name: 'example-runtime' } }], volume_mounts: [{ name: 'native-api', mountPath: '/opt/egregon-example', readOnly: true }] } },
] +

// Full team memory is a separate, named subsystem, not an implicit dependency of the simple chat.
(import 'memory/install.libsonnet') +
(
  [
    egregon.template('architect', config.namespace, path='development/' + 'architect', repository_secret_name=null, parameters_schema=egregon.parameters(peers + task + {
      title: text,
      sandbox_cpu_limit: text,
      sandbox_memory_limit: text,
    }, optional=['sandbox_cpu_limit', 'sandbox_memory_limit']), configuration=config, repo_url=config.source.url, revision=config.source.revision, ext_vars=extVars + [], annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Development — ' + 'architect' }),
    egregon.template('dispatcher', config.namespace, path='development/' + 'dispatcher', repository_secret_name=null, parameters_schema=egregon.parameters({ name: label, creator_namespace: label, creator_name: text }), configuration=config, repo_url=config.source.url, revision=config.source.revision, ext_vars=extVars + [], annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Development — ' + 'dispatcher' }),
    egregon.template('researcher', config.namespace, path='development/' + 'researcher', repository_secret_name=null, parameters_schema=egregon.parameters(workers), configuration=config, repo_url=config.source.url, revision=config.source.revision, ext_vars=extVars + [], annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Development — ' + 'researcher' }),
    egregon.template('qa', config.namespace, path='development/' + 'qa', repository_secret_name=null, parameters_schema=egregon.parameters(workers), configuration=config, repo_url=config.source.url, revision=config.source.revision, ext_vars=extVars + [], annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Development — ' + 'qa' }),
    egregon.template('chat', config.namespace, path='development/' + 'chat', repository_secret_name=null, parameters_schema=egregon.parameters({ name: label, namespace: label, sandbox: label }, required=false), configuration=config, repo_url=config.source.url, revision=config.source.revision, ext_vars=extVars + [], annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Development — ' + 'chat' }),
  ] + [
    egregon.template('implementer-' + effort, config.namespace, path='development/' + 'implementer', repository_secret_name=null, parameters_schema=egregon.parameters(workers), configuration=config, repo_url=config.source.url, revision=config.source.revision, ext_vars=extVars + [{ name: 'implementer_effort', value: effort, code: false }], annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Development — ' + 'implementer-' + effort })
    for effort in ['medium', 'high', 'xhigh']
  ]
) +

// Task creator chat. The role text and skills are inside this example.
egregon.agent(
  'chat',
  config.namespace,
  model=std.get(config.models.chat, 'model', 'gpt-6.3-astra'),
  route=config.models.chat.route,
  effort=config.models.chat.effort,
  smart_compaction=true,
  autostart=false,
  complete_protection={ enabled: false },
  default_bucket={ kind: 'ClusterBucket', name: 'files' },
  automatic_memory_enabled=false,
  prompts={
    '00-main': (importstr 'chat/prompts/main.md') % { namespace: config.namespace },
    '01-dsl': (importstr 'chat/prompts/dsl.md') % { project: config.project },
    '02-chunk-context': importstr 'prompts/chunk-context.md',
    '03-reasoning-memory': (importstr 'prompts/reasoning-memory.md') % { namespace: config.namespace, project: config.project },
    '04-context': importstr 'prompts/context.md',
    '05-topic-mental-models': (importstr 'chat/prompts/topic-mental-models.md') % { namespace: config.namespace },
    '10-egregon': (importstr 'chat/prompts/egregon.md') % { namespace: config.namespace },
  },
  prompts_selectors={
    '20-development': egregon.promptSelector(config.namespace, 'development-shared'),
  },
  sandbox_name='chats',
  retain={ banks: ['default'] },
  wave=1,
  labels={ chat: 'true', 'app.kubernetes.io/instance': 'chat', 'development.egregon.ai/role': 'chat' },
  annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Chat — chat' },
)
+

// Persistent dispatcher. Task agents are declared in architect/main.jsonnet.
(
  local name = 'dispatcher'; local creator_namespace = config.creator.namespace; local creator_name = config.creator.name;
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
                  '10-common.00-platform': (importstr 'prompts/common.md') % { namespace: config.namespace },
                  '10-common.10-dsl': (importstr 'chat/prompts/dsl.md') % { project: config.project },
                  '10-common.20-context': importstr 'prompts/context.md',
                  '40-development.00-cli': importstr 'prompts/platform/cli.md',
                  '40-development.10-github': importstr 'prompts/platform/github.md',
                  '40-development.20-project': std.manifestJson({ repository: config.repository, base_branch: config.base_branch, github: config.github }) + '\n' + config.project_instructions,
                  '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: name }, role: 'dispatcher', workspace: std.extVar('workspace') }),
                } + { '30-role.00-role': importstr 'prompts/dispatcher.md' },
                wave=1,
                labels={ 'development.egregon.ai/role': 'dispatcher', 'app.kubernetes.io/instance': name, chat: 'true' },
                annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'dispatcher' + ' — ' + name })
)
