local project = import '../egregon-templates/project.libsonnet';
local k8s = import '../infra/argo/libs/k8s.libsonnet';
{
  configMap:: k8s.configMap('example-runtime', {
    'native.py': importstr 'native.py',
    'connection.json': std.manifestJson({
      server: project.native_api.server + '/clusters/' + project.workspace,
      namespace: project.namespace,
    }),
    'ca.crt': project.native_api.ca,
  }, namespace=project.namespace) {
    metadata+: { annotations: { 'egregon.ai/sync-wave': '-2' } },
  },
  volumes:: [{ name: 'example-runtime', configMap: { name: 'example-runtime' } }],
  mounts:: [{ name: 'example-runtime', mountPath: '/opt/egregon-example', readOnly: true }],
}
