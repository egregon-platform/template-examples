local config = std.parseJson(std.extVar('config'));
local egregon = import '../../lib/egregon.libsonnet';
local mmBuildQueue = import 'reflect-mm/build-queue.libsonnet';
local workerTemplate = import 'memory-worker/template.libsonnet';
local allTypes = ['world', 'experience', 'mental-models'];
local mmTypes = ['world', 'experience'];
local branches = ['canon', 'reality'];
local stages = ['extraction'];
local target(p) = 'ctx:' + p + '/' + config.project;
local accepted(p) = [
  { tags: [target(p)], match: 'all_strict' },
  { not: { tags: ['fork-policy:*', 'dispatcher:*'], match: 'any_strict' } },
];
local taskTags(t, d) = ['ctx:' + t, 'dispatcher:' + d];
local working(t, d, p) = [{ tags: taskTags(t, d) + ['ctx:' + t + '-' + p], match: 'all_strict' }];
local allowedTags(p, stage) =
  if p == 'reality' then (if stage == 'extraction' then ['kind:bug', 'kind:feature'] else [])
  else (if stage == 'extraction' then
          [
            'kind:decision',
            'kind:requirement',
            'kind:constraint',
            'kind:rationale',
            'kind:finding',
            'kind:change',
            'state:accepted',
            'state:rejected',
            'state:superseded',
            'state:implemented',
            'state:verified',
            'state:unresolved',
          ]
        else ['kind:decision', 'kind:requirement', 'kind:constraint', 'state:accepted', 'state:unresolved']) +
       ['confidence:high', 'confidence:medium', 'confidence:low'];
local workingSourcesName(task_id, p) = task_id + '-mm-' + p;
local projection(namespace, name, filter, types, recall, labels=null) = egregon.memoryProjection(
  name,
  namespace,
  bank='default',
  bank_namespace=namespace,
  projection_name=name,
  filter=filter,
  types=types,
  planner={
    model: std.get(config.models.planner, 'model', 'claude-haiku-5-5'),
    effort: config.models.planner.effort,
    route: config.models.planner.route,
    prompts: { '00-planner': importstr 'prompts/planner.md' },
  },
  recall=recall,
  wave=-2,
  labels=labels,
);
local stageTemplate(p, stage) = 'development-task-' + p + '-' + stage + '-namespaced';
{
  branches:: branches,
  allTypes:: allTypes,
  mmTypes:: mmTypes,
  acceptedFilter(p):: accepted(p),
  dispatcherID(namespace, name):: std.substr(std.sha256(namespace + '/' + name), 0, 32),
  automaticSelector(namespace, task_id):: {
    task: { namespace: namespace, matchLabels: { 'development.egregon.ai/auto-memory': task_id } },
  },
  context(namespace, task_id, dispatcher_id):: {
    task_id: task_id,
    task_tag: 'ctx:' + task_id,
    dispatcher_id: dispatcher_id,
    dispatcher_tag: 'dispatcher:' + dispatcher_id,
    bank: { namespace: namespace, name: 'default' },
    explicit_projection: { namespace: namespace, name: task_id + '-memory' },
    modern_web_guidance_projection: { namespace: namespace, name: 'default-modern-web-guidance' },
    // Acceptance may traverse proof chains outside the task's immediate reading area.
    // The existing project-wide projection is used explicitly, not a bank-level bypass.
    acceptance_projection: { namespace: namespace, name: 'default-project-memory' },
    dispatcher_projection: { namespace: namespace, name: 'default-project-memory' },
    chat_projection: { namespace: namespace, name: 'default-project-memory' },
    chat_filter: [{ tags: ['ctx:chat'], match: 'all_strict' }],
    dispatcher_filter: [{ tags: ['dispatcher:' + dispatcher_id], match: 'all_strict' }],
    processing_filter: [{ tags: taskTags(task_id, dispatcher_id), match: 'all_strict' }],
  } + {
    [p]: {
      target_tag: target(p),
      policy: task_id + '-' + p,
      tags: taskTags(task_id, dispatcher_id) + ['ctx:' + task_id + '-' + p],
      filter: accepted(p),
      fork_filter: working(task_id, dispatcher_id, p),
      merge: {
        original_filter: accepted(p),
        selection_filter: working(task_id, dispatcher_id, p),
        retag_filter: working(task_id, dispatcher_id, p),
        add_tags: [target(p), 'ctx:' + task_id],
        remove_tags: ['ctx:' + task_id + '-' + p, 'dispatcher:' + dispatcher_id],
        delete_fork: true,
      },
    }
    for p in branches
  },
  task(namespace, task_id, dispatcher_id)::
    [projection(namespace, task_id + '-memory', [{ or: [
      { and: accepted('canon') },
      { and: accepted('reality') },
      { tags: taskTags(task_id, dispatcher_id), match: 'all_strict' },
    ] }], allTypes, egregon.recallLimits.explicit)] +
    [projection(namespace,
                task_id + '-auto-' + p,
                accepted(p),
                allTypes,
                egregon.recallLimits.mentalModelInjection,
                { 'development.egregon.ai/auto-memory': task_id }) for p in branches] +
    [projection(namespace,
                workingSourcesName(task_id, p),
                working(task_id, dispatcher_id, p),
                mmTypes,
                egregon.recallLimits.explicit,
                { 'development.egregon.ai/mm-working-sources': task_id + '-' + p }) for p in branches] +
    [projection(namespace, task_id + '-candidate-' + p, [{ or: [
      { and: accepted(p) },
      { tags: ['fork-policy:' + task_id + '-' + p], match: 'all_strict' },
    ] }], ['mental-models'], egregon.recallLimits.candidate) for p in branches] +
    [
      local stageConfig(stage) = {
        input_filter: [{ tags: taskTags(task_id, dispatcher_id), match: 'all_strict' }],
        tag_validation_filter: if std.length(allowedTags(p, stage)) == 0 then []
        else [{ tags: allowedTags(p, stage), match: 'within_strict' }],
        output_remove_tags: ['ctx:*', 'dispatcher:*'],
        output_add_tags: taskTags(task_id, dispatcher_id) + ['ctx:' + task_id + '-' + p] +
                         (if p == 'reality' then ['state:implemented'] else []),
        queue: egregon.memoryQueue(stageTemplate(p, stage), stage, 1, template_prefix=config.namespace + '-'),
      };
      // Complete MM routing of the branch: the task's own documents (input_filter) and the accepted originals it develops
      // (fork_from_filter). Build reads accepted OR own working sources; delta only the working sources.
      local sources = { memory_selectors: {
        accepted: { namespace: namespace, matchLabels: { 'development.egregon.ai/mm-sources': p } },
        working: { namespace: namespace, matchLabels: { 'development.egregon.ai/mm-working-sources': task_id + '-' + p } },
      } };
      local stage(source, queue=null, remove=[], add=[]) = source {
        tag_validation_filter: [],
        output_remove_tags: remove,
        output_add_tags: add,
        [if queue != null then 'queue']: queue,
      };
      egregon.memoryPolicy(task_id + '-' + p,
                           namespace,
                           bank='default',
                           policy_name=task_id + '-' + p,
                           extraction=stageConfig('extraction'),
                           mental_models={
                             input_filter: working(task_id, dispatcher_id, p),
                             fork_from_filter: accepted(p),
                             reflect_profile: { namespace: namespace, name: 'mm-selector' },
                             candidate_projection: { namespace: namespace, name: task_id + '-candidate-' + p },
                             agent_template: egregon.mmKeeperTemplate({ namespace: namespace, name: task_id + '-candidate-' + p }, knowledge_kind=p, template_prefix=config.namespace + '-'),
                             mental_model_build: stage(sources, mmBuildQueue(p) { max_workers: 1 }),
                             mental_model_delta_ops: stage({ memory_projection: { namespace: namespace, name: workingSourcesName(task_id, p) } },
                                                           remove=[target(p)],
                                                           add=taskTags(task_id, dispatcher_id) + ['ctx:' + task_id + '-' + p]),
                             mental_model_merge: stage(sources),
                           },
                           fork=true,
                           wave=-1)
      for p in branches
    ],
  registrations(namespace, sandbox_image)::
    local registration(p, stage, name, revision) =
      workerTemplate('development/memory/task-extraction', ['memory_queue', 'task'])(
        sandbox_image=sandbox_image,
        repository_secret_namespace=namespace,
        revision=revision,
        name=name,
      ) {
        spec+: { source+: {
          directory+: { jsonnet+: { extVars+: [
            { name: 'projection', value: p, code: false },
            { name: 'stage', value: stage, code: false },
          ] } },
        } },
      };
    [registration(p, stage, stageTemplate(p, stage), config.source.revision) for p in branches for stage in stages],
}
