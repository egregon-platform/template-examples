local setup = import '../lib/setup.libsonnet';
local project = import '../egregon-templates/project.libsonnet';
local egregon = import '../egregon-templates/libs/egregon.libsonnet';
setup.base + [
  egregon.template('request-workflow', project.namespace,
    path='workflow/worker', repository_secret_name=null,
    parameters_schema={ type: 'object', additionalProperties: false },
    ext_vars=[
      { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
      { name: 'app_name', value: '$EGREGON_TEMPLATE_APP_NAME', code: false },
    ]),
  {
    apiVersion: 'egregon.ai/v1alpha1', kind: 'Queue',
    metadata: { name: 'requests', namespace: project.namespace },
    spec: {
      max_workers: 2, persistent_workers: false,
      template_ref: { kind: 'Template', name: 'request-workflow' },
      parameters: {}, input_selector: { matchLabels: { 'queue-input': 'request-workflow' } },
    },
  },
  {
    apiVersion: 'egregon.ai/v1alpha1', kind: 'ExternalClient',
    metadata: { name: 'workflow-client', namespace: project.namespace },
    spec: { key_policy: { ttl: '24h', auto_rotate: false } },
  },
] + egregon.grant(project.namespace + '-workflow-identity', null,
  egregon.nativeGroupName(project.workspace, project.namespace, 'example-agents'), [
    { apiGroups: ['authentication.k8s.io'], resources: ['selfsubjectreviews'], verbs: ['create'] },
  ], principal_kind='Group')
