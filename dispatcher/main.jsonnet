local egregon = import '../lib/egregon.libsonnet';
local k8s = import '../lib/k8s.libsonnet';
local config = std.parseJson(std.extVar('config'));
local workspace = std.extVar('workspace');
local name = 'dispatcher';
local creator_namespace = config.creator.namespace;
local creator_name = config.creator.name;
local context = {
  creator: { namespace: creator_namespace, name: creator_name },
  dispatcher: { namespace: config.namespace, name: name },
  dispatcher_id: std.substr(std.sha256(config.namespace + '/' + name), 0, 32),
  memory: {
    bank: { namespace: config.memory_namespace, name: 'default' },
    explicit_projection: { namespace: config.memory_namespace, name: 'default-project-memory' },
    modern_web_guidance_projection: { namespace: config.memory_namespace, name: 'default-modern-web-guidance' },
    acceptance_projection: { namespace: config.memory_namespace, name: 'default-project-memory' },
  },
};
[
  { apiVersion: 'v1', kind: 'Namespace', metadata: { name: config.namespace, annotations: { 'egregon.ai/sync-wave': '-4' } } },
  k8s.configMap('example-runtime', {
    'native.py': importstr 'native.py',
    'connection.json': std.manifestJson({ server: config.native_api.server + '/clusters/' + workspace, namespace: config.namespace }),
    'ca.crt': config.native_api.ca,
  }, namespace=config.namespace, annotations={ 'egregon.ai/sync-wave': '-2' }),
  egregon.agentsGroup('dispatcher', config.namespace, agents={ dispatcher: name }, wave=-2),
  k8s.configMap('development-skills', {
    devops: importstr 'skills/devops.md',
    'modern-web-guidance': (importstr 'skills/modern-web-guidance.md') % { namespace: config.memory_namespace },
  }, namespace=config.namespace, annotations={ 'egregon.ai/skill': 'true', 'egregon.ai/sync-wave': '-2' }),
  k8s.configMap('example-echo-a2ui',
                { 'echo-a2ui': importstr 'skills/echo-a2ui.md' },
                namespace=config.namespace,
                annotations={ 'egregon.ai/skill': 'true' }),
] +
// One trusted dispatcher, with the original administrative capabilities.
egregon.grant(config.namespace + '-dispatcher',
              null,
              egregon.nativeGroupName(workspace, config.namespace, 'dispatcher'),
              [
                { apiGroups: ['*'], resources: ['*'], verbs: ['*'] },
                { nonResourceURLs: ['*'], verbs: ['*'] },
              ],
              principal_kind='Group') +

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
                '10-common.10-dsl': (importstr 'prompts/dsl.md') % { project: config.project },
                '10-common.20-context': importstr 'prompts/context.md',
                '40-development.00-cli': importstr 'prompts/cli.md',
                '40-development.10-github': importstr 'prompts/github.md',
                '40-development.20-project': std.manifestJson({ repository: config.repository, base_branch: config.base_branch, github: config.github }) + '\n' + config.project_instructions,
                '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: name }, role: 'dispatcher', workspace: std.extVar('workspace') }),
              } + { '30-role.00-role': importstr 'prompts/dispatcher.md' },
              wave=1,
              labels={ 'development.egregon.ai/role': 'dispatcher', 'app.kubernetes.io/instance': name, chat: 'true' },
              annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'dispatcher' + ' — ' + name })
