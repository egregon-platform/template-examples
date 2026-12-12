// A complete chat: one Agent, its Sandbox, one skill, and explicit permissions.
local egregon = import '../lib/egregon.libsonnet';
local k8s = import '../lib/k8s.libsonnet';
local config = std.parseJson(std.extVar('config'));
local workspace = std.extVar('workspace');
local chatGroup = egregon.nativeGroupName(workspace, config.namespace, 'chat');

[
  { apiVersion: 'v1', kind: 'Namespace', metadata: { name: config.namespace, annotations: { 'egregon.ai/sync-wave': '-4' } } },

  // Skills are discoverable ConfigMaps, not automatically injected prompt text.
  k8s.configMap('chat-skills', {
    'answer-checklist': importstr 'skills/answer-checklist.md',
  }, namespace=config.namespace, annotations={
    'egregon.ai/skill': 'true',
    'egregon.ai/sync-wave': '-2',
  }),

  egregon.agentsGroup('chat', config.namespace, agents={ chat: 'chat' }, wave=-2),

  // The Sandbox runs tools. The Agent below performs the model calls.
  egregon.sandbox('chat',
                  config.namespace,
                  config.sandbox_image,
                  wave=1,
                  resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '500m', memory: '512Mi' } }),
] +

// Workspace entry and access to the skill catalogue; no Workspace-administrator grant.
egregon.grant(config.namespace + '-chat-entry', null, chatGroup, [
  { nonResourceURLs: ['/'], verbs: ['access'] },
  egregon.permission(['clustermcps'], ['skills'], ['get', 'list_skills', 'read_skill']),
], principal_kind='Group') +
egregon.grant('chat-skills', config.namespace, chatGroup, [
  { apiGroups: [''], resources: ['configmaps'], resourceNames: ['chat-skills'], verbs: ['get'] },
  egregon.permission(['agents'], ['chat'], ['get', 'Complete', 'Wait']),
], principal_kind='Group') +

// The constructor stores these named prompt parts in a private ConfigMap and
// attaches it through Agent.spec.prompts_selectors. No other example is imported.
egregon.agent('chat',
              config.namespace,
              model=std.get(config, 'model', 'gpt-6.3-astra'),
              route=config.route,
              effort=config.effort,
              sandbox_name='chat',
              autostart=false,
              automatic_memory_enabled=false,
              prompts={
                '10-role': importstr 'prompts/chat.md',
                '20-instructions': config.instructions,
                '30-skill': 'Before preparing a structured answer, read the local skill with: egregon clustermcp/skills/read_skill --args ' +
                            std.manifestJsonMinified({ skill: config.namespace + '/chat-skills/answer-checklist' }),
              },
              wave=1,
              annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Example — chat' })
