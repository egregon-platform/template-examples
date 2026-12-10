local project = import '../egregon-templates/project.libsonnet';
local egregon = import '../egregon-templates/libs/egregon.libsonnet';
local name = std.get(project, 'watchdog_name', 'watchdog');
// This separate example observes an existing team namespace; it does not own that namespace or its team setup.
[
  egregon.agentsGroup(name + '-observers', project.namespace, agents={ watchdog: name }, wave=-2),
] + egregon.grant(project.namespace + '-' + name + '-entry', null,
  egregon.nativeGroupName(project.workspace, project.namespace, name + '-observers'),
  [{ nonResourceURLs: ['/'], verbs: ['access'] }], principal_kind='Group') +
(import '../egregon-templates/development/watchdog/main.jsonnet')(
  name=name, namespace=project.namespace,
  idle_seconds=std.toString(std.get(project, 'idle_seconds', 300)),
  schedule=std.get(project, 'schedule', '* * * * *'))
