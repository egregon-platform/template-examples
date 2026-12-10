local egregon = import '../../lib/egregon.libsonnet';
local k8s = import '../../lib/k8s.libsonnet';
local config = std.parseJson(std.extVar('config'));
local workspace = std.extVar('workspace');

// The bank/projections/policies are in config.libsonnet; execution roles live in the named folders below.
[
  egregon.agentsGroup('reflect-researchers', config.namespace, selectors={
    researchers: { matchLabels: { 'memory.egregon.ai/role': 'reflect-researcher' } },
    low: { matchExpressions: [{ key: 'memory.egregon.ai/role', operator: 'In', values: ['low-researcher', 'low-helper', 'mm-researcher'] }] },
  }),
] + egregon.grant(config.namespace + '-reflect-helper-sources',
                  null,
                  egregon.nativeGroupName(workspace, config.namespace, 'reflect-researchers'),
                  [
                    egregon.permission(['clustertemplates'], [config.namespace + '-reflect-helper-namespaced', config.namespace + '-reflect-low-helper-namespaced'], ['get']),
                  ],
                  principal_kind='Group') +
(import 'bank-and-policies.libsonnet')(config.namespace, workspace) +
(import 'reflect.libsonnet')(config.namespace) +
(import 'chat.libsonnet')(config.namespace) +
(import 'task.libsonnet').registrations(config.namespace, config.sandbox_image) +
(import 'reflect-low/templates.libsonnet')(config.sandbox_image) +
(import 'reflect-mm/templates.libsonnet')(config.sandbox_image) +
(import 'mm-keeper/templates.libsonnet')(config.sandbox_image) + [
  (import 'reflect-helper/template.jsonnet')(config.sandbox_image),
  (import 'reflect-researcher/template.jsonnet')(config.sandbox_image),
]
