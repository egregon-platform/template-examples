local project = import '../egregon-templates/project.libsonnet';
// The board data is deliberately an ordinary input, separate from the View's program.
[
  {
    apiVersion: 'egregon.ai/v1alpha1', kind: 'View',
    metadata: { name: 'release-board', namespace: project.namespace,
      annotations: { 'egregon.ai/display-name': 'Example — release board' } },
    spec: {
      programPath: 'view.jsonnet', refreshInterval: '15s',
      parameters: { configMap: 'release-board' },
    },
  },
]
