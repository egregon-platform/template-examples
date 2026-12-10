local egregon = import '../../lib/egregon.libsonnet';
local k8s = import '../../lib/k8s.libsonnet';
local config = std.parseJson(std.extVar('config'));
local prefix = 'wf-' + std.substr(std.sha256(std.extVar('app_name')), 0, 12);
local roles = ['intake', 'budget', 'requirements', 'writer'];
local agents = { [role]: prefix + '-' + role for role in roles };
local principals = { [role]: egregon.principal(std.extVar('workspace'), config.namespace, agents[role]) for role in roles };

[
  k8s.configMap(prefix + '-scripts', {
    'steps.py': importstr '../steps.py',
    'config.json': std.manifestJson({
      namespace: config.namespace,
      run_name: prefix,
      state_name: prefix + '-state',
      agents: agents,
      principals: principals,
    }),
  }, namespace=config.namespace, annotations={ 'egregon.ai/sync-wave': '-2' }),
  egregon.sandbox(prefix,
                  config.namespace,
                  config.sandbox_image,
                  resources={ requests: { cpu: '100m', memory: '128Mi' }, limits: { cpu: '1', memory: '1Gi' } }) {
    spec+: {
      volumes: [
        { name: 'native-api', configMap: { name: 'example-runtime' } },
        { name: 'workflow-scripts', configMap: { name: prefix + '-scripts' } },
      ],
      volume_mounts: [
        { name: 'native-api', mountPath: '/opt/egregon-example', readOnly: true },
        { name: 'workflow-scripts', mountPath: '/opt/request-workflow', readOnly: true },
      ],
    },
  },
] +

// INTAKE
egregon.grant(agents.intake + '-state', config.namespace, principals.intake, [
  { apiGroups: [''], resources: ['configmaps'], resourceNames: [prefix + '-state'], verbs: ['get', 'update'] },
  { apiGroups: ['egregon.ai'], resources: ['agents'], resourceNames: std.objectValues(agents), verbs: ['get', 'message'] },
  { apiGroups: ['egregon.ai'], resources: ['mcps'], verbs: ['get', 'reply'] },
  { apiGroups: [''], resources: ['configmaps'], verbs: ['create'] },
]) +
egregon.agent(agents.intake,
              config.namespace,
              model=config.models.workflow.model,
              route=config.models.workflow.route,
              effort=config.models.workflow.effort,
              sandbox_name=prefix,
              autostart=false,
              complete_protection={ enabled: false },
              automatic_memory_enabled=false,
              prompts={ '10-workflow': importstr '../prompts/common.md', '20-step': importstr '../prompts/intake.md' },
              labels={ 'examples.egregon.ai/workflow': prefix, 'queue-input': 'request-workflow' },
              annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Workflow — intake' }) +

// BUDGET
egregon.grant(agents.budget + '-state', config.namespace, principals.budget, [
  { apiGroups: [''], resources: ['configmaps'], resourceNames: [prefix + '-state'], verbs: ['get', 'update'] },
  { apiGroups: ['egregon.ai'], resources: ['agents'], resourceNames: std.objectValues(agents), verbs: ['get', 'message'] },
  { apiGroups: ['egregon.ai'], resources: ['mcps'], verbs: ['get', 'reply'] },
]) +
egregon.agent(agents.budget,
              config.namespace,
              model=config.models.workflow.model,
              route=config.models.workflow.route,
              effort=config.models.workflow.effort,
              sandbox_name=prefix,
              autostart=false,
              complete_protection={ enabled: false },
              automatic_memory_enabled=false,
              prompts={ '10-workflow': importstr '../prompts/common.md', '20-step': importstr '../prompts/budget.md' },
              labels={ 'examples.egregon.ai/workflow': prefix },
              annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Workflow — budget' }) +

// REQUIREMENTS
egregon.grant(agents.requirements + '-state', config.namespace, principals.requirements, [
  { apiGroups: [''], resources: ['configmaps'], resourceNames: [prefix + '-state'], verbs: ['get', 'update'] },
  { apiGroups: ['egregon.ai'], resources: ['agents'], resourceNames: std.objectValues(agents), verbs: ['get', 'message'] },
  { apiGroups: ['egregon.ai'], resources: ['mcps'], verbs: ['get', 'reply'] },
]) +
egregon.agent(agents.requirements,
              config.namespace,
              model=config.models.workflow.model,
              route=config.models.workflow.route,
              effort=config.models.workflow.effort,
              sandbox_name=prefix,
              autostart=false,
              complete_protection={ enabled: false },
              automatic_memory_enabled=false,
              prompts={ '10-workflow': importstr '../prompts/common.md', '20-step': importstr '../prompts/requirements.md' },
              labels={ 'examples.egregon.ai/workflow': prefix },
              annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Workflow — requirements' }) +

// WRITER
egregon.grant(agents.writer + '-state', config.namespace, principals.writer, [
  { apiGroups: [''], resources: ['configmaps'], resourceNames: [prefix + '-state'], verbs: ['get', 'update'] },
  { apiGroups: ['egregon.ai'], resources: ['agents'], resourceNames: std.objectValues(agents), verbs: ['get', 'message'] },
  { apiGroups: ['egregon.ai'], resources: ['mcps'], verbs: ['get', 'reply'] },
]) +
egregon.agent(agents.writer,
              config.namespace,
              model=config.models.workflow.model,
              route=config.models.workflow.route,
              effort=config.models.workflow.effort,
              sandbox_name=prefix,
              autostart=false,
              complete_protection={ enabled: false },
              automatic_memory_enabled=false,
              prompts={ '10-workflow': importstr '../prompts/common.md', '20-step': importstr '../prompts/writer.md' },
              labels={ 'examples.egregon.ai/workflow': prefix },
              annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Workflow — writer' })
