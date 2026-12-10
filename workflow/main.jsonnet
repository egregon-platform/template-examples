local egregon = import '../lib/egregon.libsonnet';
local k8s = import '../lib/k8s.libsonnet';
local config = std.parseJson(std.extVar('config'));
local workspace = std.extVar('workspace');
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
                  principal_kind='Group') + [
  // Queue launches this source once for each independent workflow instance.
  egregon.template('request-workflow',
                   config.namespace,
                   path='workflow/worker',
                   repository_secret_name=null,
                   configuration=config,
                   repo_url=config.source.url,
                   revision=config.source.revision,
                   parameters_schema={ type: 'object', additionalProperties: false },
                   ext_vars=[
                     { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
                     { name: 'app_name', value: '$EGREGON_TEMPLATE_APP_NAME', code: false },
                   ]),
  {
    apiVersion: 'egregon.ai/v1alpha1',
    kind: 'Queue',
    metadata: { name: 'requests', namespace: config.namespace },
    spec: {
      max_workers: 2,
      persistent_workers: false,
      template_ref: { kind: 'Template', name: 'request-workflow' },
      parameters: {},
      input_selector: { matchLabels: { 'queue-input': 'request-workflow' } },
    },
  },
  {
    apiVersion: 'egregon.ai/v1alpha1',
    kind: 'ExternalClient',
    metadata: { name: 'workflow-client', namespace: config.namespace },
    spec: { key_policy: { ttl: '24h', auto_rotate: false } },
  },
] + egregon.grant(config.namespace + '-workflow-identity',
                  null,
                  egregon.nativeGroupName(workspace, config.namespace, 'example-agents'),
                  [
                    { apiGroups: ['authentication.k8s.io'], resources: ['selfsubjectreviews'], verbs: ['create'] },
                  ],
                  principal_kind='Group')
