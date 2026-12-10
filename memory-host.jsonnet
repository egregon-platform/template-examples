// Namespace bootstrap, applied by the installation operator before using memory.
// This shared lazy host is not an output of the setup Run: with no members it is
// intentionally Suspended and must not block that Run's sync-wave health barrier.
local egregon = import 'egregon-templates/libs/egregon.libsonnet';
local project = import 'egregon-templates/project.libsonnet';
egregon.sandbox('memory-workers', project.namespace, project.sandbox_image,
  resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '2', memory: '2Gi' } })
