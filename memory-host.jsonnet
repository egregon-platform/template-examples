// Namespace bootstrap, applied by the installation operator before using memory.
// This shared lazy host is not an output of the setup Run: with no members it is
// intentionally Suspended and must not block that Run's sync-wave health barrier.
local egregon = import 'egregon-templates/libs/egregon.libsonnet';
local project = import 'egregon-templates/project.libsonnet';
function(namespace_uid)
  egregon.sandbox('memory-workers', project.namespace, project.sandbox_image,
  resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '2', memory: '2Gi' } }) {
  // Agent references are runtime members. Keep a stable owner so collecting the
  // last temporary worker cannot collect this namespace-lifetime shared host.
  metadata+: { ownerReferences: [{
    apiVersion: 'v1', kind: 'Namespace', name: project.namespace, uid: namespace_uid,
  }] },
}
