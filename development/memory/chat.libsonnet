local config = std.parseJson(std.extVar('config'));
local egregon = import '../../lib/egregon.libsonnet';
local workerTemplate = import 'memory-worker/template.libsonnet';
local mmQueue = import 'reflect-mm/queue.libsonnet';
local modelTags = [
  'kind:idea',
  'kind:hypothesis',
  'kind:assumption',
  'kind:decision',
  'kind:requirement',
  'kind:constraint',
  'kind:plan',
  'kind:rationale',
  'kind:finding',
  'kind:problem',
  'kind:change',
  'kind:question',
  'state:proposed',
  'state:accepted',
  'state:rejected',
  'state:superseded',
  'state:implemented',
  'state:verified',
  'state:unresolved',
];
local stages = ['extraction'];
local templateName(stage) = 'development-chat-' + stage + '-namespaced';
local registration(stage, name, revision) =
  workerTemplate('development/memory/chat-extraction', ['memory_queue', 'task'])(
    sandbox_image=config.sandbox_image,
    revision=revision,
    name=name,
  ) {
    metadata+: { annotations+: { 'argocd.argoproj.io/sync-wave': '-1' } },
    spec+: { source+: {
      directory+: { jsonnet+: { extVars+: [{ name: 'stage', value: stage, code: false }] } },
    } },
  };

function(namespace='development', bank='default', name='chat')
  local stageConfig(stage) = {
    input_filter: [{ tags: ['chat:true'], match: 'all_strict' }],
    tag_validation_filter: [{ tags: modelTags, match: 'within_strict' }],
    output_remove_tags: [],
    output_add_tags: ['ctx:chat'],
    queue: egregon.memoryQueue(templateName(stage), stage, 1, template_prefix=config.namespace + '-'),
  };
  // Prepared topic documents and later updates use the ordinary MM pipeline over chat facts only.
  local mmStage(queue=null) = {
    memory_projection: { namespace: namespace, name: bank + '-mm-sources-chat' },
    tag_validation_filter: [],
    output_remove_tags: [],
    output_add_tags: [],
    [if queue != null then 'queue']: queue,
  };
  [registration(stage, templateName(stage), config.source.revision) for stage in stages] + [
    egregon.memoryPolicy(
      name,
      namespace,
      bank=bank,
      policy_name='chat',
      extraction=stageConfig('extraction'),
      mental_models={
        input_filter: [{ tags: ['ctx:chat'], match: 'all_strict' }],
        reflect_profile: { namespace: namespace, name: 'mm-selector' },
        candidate_projection: { namespace: namespace, name: bank + '-mm-candidates-chat' },
        agent_template: egregon.mmKeeperTemplate({ namespace: namespace, name: bank + '-mm-candidates-chat' }, template_prefix=config.namespace + '-'),
        mental_model_build: mmStage(mmQueue),
        mental_model_delta_ops: mmStage(),
        mental_model_merge: mmStage(),
      },
      annotations={ 'argocd.argoproj.io/sync-wave': '1' },
    ),
  ]
