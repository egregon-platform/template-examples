local setup = import '../lib/setup.libsonnet';
local egregon = import '../egregon-templates/libs/egregon.libsonnet';
local project = import '../egregon-templates/project.libsonnet';
setup.base + setup.admin + setup.memory + setup.skills +
(import '../lib/development-shared.libsonnet') + [
  egregon.sandbox('chats', project.namespace, project.sandbox_image, wave=1,
    resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '2', memory: '3Gi' } }),
] +
(import '../egregon-templates/development/chat/main.jsonnet')(
  'chat', project.namespace, 'chats')
