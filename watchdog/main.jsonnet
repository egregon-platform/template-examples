local config = std.parseJson(std.extVar('config'));
local egregon = import '../lib/egregon.libsonnet';
local k8s = import '../lib/k8s.libsonnet';
local workspace = std.extVar('workspace');
local mount = '/opt/egregon-watchdog';

local name = config.watchdog_name;
local namespace = config.namespace;
local idle_seconds = config.idle_seconds;
local schedule = config.schedule;
local principal = egregon.principal(workspace, namespace, name);
local watchdogConfig = {
  name: name,
  namespace: namespace,
  server: config.native_api.server + '/clusters/' + workspace,
  ca: config.native_api.ca,
  idle_seconds: idle_seconds,
};
[egregon.agentsGroup(name + '-observers', namespace, agents={ watchdog: name }, wave=-2)] +
egregon.grant(namespace + '-' + name + '-entry',
              null,
              egregon.nativeGroupName(workspace, namespace, name + '-observers'),
              [{ nonResourceURLs: ['/'], verbs: ['access'] }],
              principal_kind='Group') + [
  k8s.configMap(name + '-config', {
    'watchdog.py': importstr 'watchdog.py',
    'config.json': std.manifestJson(watchdogConfig),
    crontab: schedule + ' python3 ' + mount + '/watchdog.py --tick\n',
  }, namespace=namespace, annotations={ 'egregon.ai/sync-wave': '-2' }),
  egregon.sandbox(name,
                  namespace,
                  image=config.sandbox_image,
                  wave=1,
                  resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '500m', memory: '256Mi' } }) {
    spec+: {
      volumes: [
        { name: 'watchdog-config', configMap: { name: name + '-config' } },
        { name: 'watchdog-cron', configMap: { name: name + '-config', items: [{ key: 'crontab', path: 'crontab' }] } },
      ],
      volume_mounts: [
        { name: 'watchdog-config', mountPath: mount, readOnly: true },
        // /work is the input convention: the executor links this into each member directory after creating it.
        { name: 'watchdog-cron', mountPath: '/work/.egregon/cron', readOnly: true },
      ],
    },
  },
] + egregon.grant(name + '-observe', namespace, principal, [
  { apiGroups: ['egregon.ai'], resources: ['agents', 'templateruns'], verbs: ['get', 'list'] },
  // Native RBAC cannot select recipients by role label; the detector/prompt restrict work to verified teams.
  { apiGroups: ['egregon.ai'], resources: ['agents'], verbs: ['message', 'read_transcript', 'read_compacted_transcript'] },
  egregon.permission(['agents'], [name], ['Complete', 'Wait'] + egregon.smartCompactionVerbs),
]) + egregon.agent(name,
                   namespace,
                   model=std.get(config.models.watchdog, 'model', 'gpt-6.1-sol'),
                   route=config.models.watchdog.route,
                   effort=config.models.watchdog.effort,
                   sandbox_name=name,
                   autostart=false,
                   passive=false,
                   complete_protection={ enabled: false },
                   automatic_memory_enabled=false,
                   smart_compaction=true,
                   // No idle_timeout: the member-local scheduler needs its runtime, not a perpetual model turn.
                   prompts={ '10-watchdog': importstr 'prompt.md' },
                   wave=1,
                   labels={ 'app.kubernetes.io/instance': name, 'development.egregon.ai/role': 'watchdog' },
                   annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Watchdog — ' + name })
