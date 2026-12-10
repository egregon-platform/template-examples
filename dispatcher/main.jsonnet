local setup = import '../lib/setup.libsonnet';
local project = import '../egregon-templates/project.libsonnet';
setup.base + setup.admin + setup.memory + setup.skills +
(import '../lib/development-shared.libsonnet') +
(import '../egregon-templates/development/dispatcher/main.jsonnet')(
  'dispatcher', project.creator.namespace, project.creator.name)
