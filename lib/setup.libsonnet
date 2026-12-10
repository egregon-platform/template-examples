local egregon = import '../egregon-templates/libs/egregon.libsonnet';
local k8s = import '../infra/argo/libs/k8s.libsonnet';
local project = import '../egregon-templates/project.libsonnet';
local runtime = import '../runtime/runtime.libsonnet';
local group = egregon.nativeGroupName(project.workspace, project.namespace, 'example-agents');
{
  // Namespace and API trust are installation inputs, not credentials from the author's environment.
  base:: [
    { apiVersion: 'v1', kind: 'Namespace', metadata: { name: project.namespace, annotations: { 'egregon.ai/sync-wave': '-4' } } },
    runtime.configMap,
    egregon.agentsGroup('example-agents', project.namespace,
      selectors={ members: { matchLabels: { 'examples.egregon.ai/install': project.namespace } } }, wave=-2),
  ] + egregon.grant(project.namespace + '-entry', null, group,
    [{ nonResourceURLs: ['/'], verbs: ['access'] }], principal_kind='Group'),

  // The existing development team is a Workspace-administrative example. It has no host/physical-cluster adapters.
  admin:: [egregon.agentsGroup('example-administrators', project.namespace,
    selectors={ members: { matchExpressions: [{ key: 'development.egregon.ai/role', operator: 'In',
      values: ['chat', 'dispatcher', 'architect', 'implementation-lead', 'reviewer', 'implementer', 'researcher', 'qa'] }] } }, wave=-2)] +
    egregon.grant(project.namespace + '-admin', null,
    egregon.nativeGroupName(project.workspace, project.namespace, 'example-administrators'), [
    { apiGroups: ['*'], resources: ['*'], verbs: ['*'] },
    { nonResourceURLs: ['*'], verbs: ['*'] },
  ], principal_kind='Group'),

  skills:: [
    egregon.echoSkill(project.namespace, 'example'),
    egregon.viewSkill(project.namespace, 'example'),
    k8s.configMap('development-skills', {
      devops: project.prompt(importstr '../egregon-templates/development/init/skills/devops.md'),
      'template-launch': project.prompt(importstr '../egregon-templates/development/init/skills/template-launch.md'),
      'modern-web-guidance': project.prompt(importstr '../egregon-templates/development/init/skills/modern-web-guidance.md'),
    }, namespace=project.namespace) {
      metadata+: { annotations: { 'egregon.ai/skill': 'true', 'egregon.ai/sync-wave': '-2' } },
    },
    k8s.configMap('development-team-skills', {
      'template-launch': project.prompt(importstr '../egregon-templates/development/init/skills/team-template-launch.md'),
    }, namespace=project.namespace) {
      metadata+: { annotations: { 'egregon.ai/skill': 'true', 'egregon.ai/sync-wave': '-2' } },
    },
  ],

  memory::
    [egregon.agentsGroup('reflect-researchers', project.namespace, selectors={
      researchers: { matchLabels: { 'memory.egregon.ai/role': 'reflect-researcher' } },
      low: { matchExpressions: [{ key: 'memory.egregon.ai/role', operator: 'In', values: ['low-researcher', 'low-helper', 'mm-researcher'] }] },
    })] + egregon.grant(project.namespace + '-reflect-helper-sources', null,
      egregon.nativeGroupName(project.workspace, project.namespace, 'reflect-researchers'), [
        egregon.permission(['clustertemplates'], [project.memoryTemplate('reflect-helper-namespaced'), project.memoryTemplate('reflect-low-helper-namespaced')], ['get']),
      ], principal_kind='Group') +
    (import '../egregon-templates/development/init/memory.libsonnet')(project.namespace, project.workspace) +
    (import '../egregon-templates/development/init/reflect-low.libsonnet')(project.namespace) +
    (import '../egregon-templates/development/init/chat.libsonnet')(project.namespace) +
    (import '../egregon-templates/development/team/memory.libsonnet').registrations(project.namespace, project.sandbox_image) +
    (import '../egregon-templates/reflect-low/templates.libsonnet')(project.sandbox_image) +
    (import '../egregon-templates/reflect-mm/templates.libsonnet')(project.sandbox_image) +
    (import '../egregon-templates/mm-keeper/templates.libsonnet')(project.sandbox_image) +
    [
      (import '../egregon-templates/reflect-helper/template.jsonnet')(project.sandbox_image),
      (import '../egregon-templates/reflect-researcher/template.jsonnet')(project.sandbox_image),
    ],
}
