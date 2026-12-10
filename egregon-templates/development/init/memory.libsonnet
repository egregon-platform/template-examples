local project = import '../../project.libsonnet';
local egregon = import '../../libs/egregon.libsonnet';
local lib = egregon;
local lowProfile = import '../../reflect-low/profile.libsonnet';
local mmQueue = import '../../reflect-mm/queue.libsonnet';
local mmBuildQueue = import '../../reflect-mm/build-queue.libsonnet';
local taskMemory = import '../team/memory.libsonnet';

function(namespace, workspace)
  local bank = 'default';
  local chatFilter = [{ tags: ['ctx:chat'], match: 'all_strict' }];
  // Static vacancy cards use exactly one tag; no chat, accepted or task policy can also select that set.
  // No extraction stage produces these facts, and Jobs receives no publish/retain capability.
  local jobsFilter = [{ tags: ['jobs'], match: 'exact' }];
  // Prepared vendor guides: all own tags stay in this namespace, never in chat/Canon/Reality/jobs.
  // As with jobs, no extraction stage publishes facts into this MM-only family.
  local modernWebGuidanceFilter = [{ tags: ['Modern_Web_Guidance:*'], match: 'within_strict' }];
  // Reuse the owner's existing, authorized Routes; no duplicate ProviderAuth or credentials in development.
  local route(name) = { kind: 'Route', namespace: 'development', name: name };
  local planner = {
    model: project.models.planner.model,
    route: project.models.planner.route,
    effort: project.models.planner.effort,
    prompts: { '00-planner': importstr '../../admin/prompts/recall-planner.md' },
  };
  // A reference corpus holds mental-model cards only and is read only explicitly, never injected automatically: no planner (ordinary recall is direct), no facts, no graph.
  local noGraph = { max_seeds: 0, skeleton: { max_new_facts: 0, max_facts_per_step: 0 }, semantic: { max_neighbors: 0 } };
  local referenceCorpusRecall = egregon.recallLimits.explicit + {
    facts+: { direct+: { max_results: 0 }, graph: noGraph },
    mental_models+: { graph: noGraph },
  };
  // The chat agents' automatic injection: cards only, as mentalModelInjection, with 3000 characters for every output channel of each projection.
  local chatInjection = egregon.recallLimits.mentalModelInjection + {
    facts+: { direct+: { max_chars: 3000 }, graph+: { max_chars: 3000 } },
    mental_models+: { direct+: { max_chars: 3000 }, graph+: { max_chars: 3000 } },
  };
  local projection(line, filter, types, automatic) = egregon.memoryProjection(
    bank + '-' + line,
    namespace,
    bank=bank,
    bank_namespace=namespace,
    projection_name=line,
    filter=filter,
    types=types,
    planner=planner,
    recall=if automatic then chatInjection else egregon.recallLimits.explicit,
    labels={
      'app.kubernetes.io/instance': bank,
      'egregon.ai/memory-mode': if automatic then 'automatic' else 'manual',
    },
  );
  // Ordinary MM families read facts from these sources; the separate candidate projections contain models.
  local mmSources(p, filter) = egregon.memoryProjection(
    bank + '-mm-sources-' + p,
    namespace,
    bank=bank,
    bank_namespace=namespace,
    projection_name='mm-sources-' + p,
    filter=filter,
    types=taskMemory.mmTypes,
    planner=planner,
    recall=egregon.recallLimits.explicit,
    labels={ 'app.kubernetes.io/instance': bank, 'development.egregon.ai/mm-sources': p },
  );
  // The candidate projection of a mental model family: the cards its keeper may be shown, planned by the shared planner. It admits only mental models and declares no direct limits; the card graph of the selector's walk carries the finite H and K of the same owner.
  local candidateProjection(line, filter) = egregon.memoryProjection(
    bank + '-mm-candidates-' + line,
    namespace,
    bank=bank,
    bank_namespace=namespace,
    projection_name='mm-candidates-' + line,
    filter=filter,
    types=['mental-models'],
    planner=planner,
    recall=egregon.recallLimits.candidate,
    labels={ 'app.kubernetes.io/instance': bank, 'development.egregon.ai/mm-candidates': line },
  );
  // The keeper of an ordinary mental model reads its model through the candidate projection of its family; the keeper of a personal one reads its own resource and takes no projection.
  local keeper(line) = egregon.mmKeeperTemplate({ namespace: namespace, name: bank + '-mm-candidates-' + line },
                                               knowledge_kind=if std.member(taskMemory.branches, line) then line else 'general');
  // Complete MM-only family over its own source projection; no extraction is implied. Only the build has a queue.
  local ordinaryPolicy(p, filter) =
    local stage(queue=null) = {
      memory_projection: { namespace: namespace, name: bank + '-mm-sources-' + p },
      tag_validation_filter: [],
      output_remove_tags: [],
      output_add_tags: [],
      [if queue != null then 'queue']: queue,
    };
    egregon.memoryPolicy(
      p,
      namespace,
      bank=bank,
      policy_name=p,
      mental_models={
        input_filter: filter,
        reflect_profile: { namespace: namespace, name: 'mm-selector' },
        candidate_projection: { namespace: namespace, name: bank + '-mm-candidates-' + p },
        agent_template: keeper(p),
        mental_model_build: stage(if std.member(taskMemory.branches, p) then mmBuildQueue(p) else mmQueue),
        mental_model_delta_ops: stage(),
        mental_model_merge: stage(),
      },
      annotations={ 'argocd.argoproj.io/sync-wave': '1' },
    );
  // Personal mental models of the development team (QA example). An architect creates one through the `mental-models` platform MCP over the working facts of a
  // neighbouring task under the same dispatcher (the model's own narrowing names the task, e.g. ctx:<task>) and follows it, itself or with its team group. The policy has
  // no input or fork filter: its targets are the PersonalMentalModel resources bound to it. Its one source is that dispatcher's working facts: no accepted Canon or
  // Reality, no mental model. Its build has a derived queue (the shared worker); its delta is the keeper's and has none.
  local personalPolicy = 'personal';
  // the permanent dispatcher Run of this init (development-dispatcher below)
  local personalSources = egregon.memoryProjection(
    bank + '-personal-sources',
    namespace,
    bank=bank,
    bank_namespace=namespace,
    projection_name='personal-sources',
    filter=[{ tags: ['dispatcher:' + taskMemory.dispatcherID(namespace, 'dispatcher')], match: 'all_strict' }],
    types=['world', 'experience'],
    planner=planner,
    recall=egregon.recallLimits.explicit,
    labels={ 'app.kubernetes.io/instance': bank, 'development.egregon.ai/personal-sources': personalPolicy },
  );
  local personalStage(queue=null) = {
    memory_projection: { namespace: namespace, name: bank + '-personal-sources' },
    tag_validation_filter: [],
    output_remove_tags: [],
    output_add_tags: [],
    [if queue != null then 'queue']: queue,
  };
  local personalCandidates = egregon.personalCandidateProjection(
    bank + '-mm-candidates-personal',
    namespace,
    bank=bank,
    bank_namespace=namespace,
    projection_name='mm-candidates-personal',
    planner=planner,
    labels={ 'app.kubernetes.io/instance': bank, 'development.egregon.ai/mm-candidates': 'personal' },
  );
  local personalMentalModels = egregon.memoryPolicy(
    personalPolicy,
    namespace,
    bank=bank,
    policy_name=personalPolicy,
    personal_mental_models={
      reflect_profile: { namespace: namespace, name: 'mm-selector' },
      candidate_projection: { namespace: namespace, name: bank + '-mm-candidates-personal' },
      agent_template: egregon.mmKeeperTemplate(),
      mental_model_build: personalStage(mmQueue),
      mental_model_delta_ops: personalStage(),
    },
    annotations={ 'argocd.argoproj.io/sync-wave': '1' },
  );
  // Native rights of the example; entry to the five tools is the shared grant of the bootstrap tenant-defaults. The creators are the architects: use of the one policy, and use and
  // delete of ALL personal mental models and subscriptions of this namespace. That namespace-wide scope is a chosen development sharing scope: the architects of this team share
  // what they create here. Exact per-resource grants (resourceNames) are possible, but are not used in this example. Every recipient needs its own source access, so the team group
  // (every role) gets use of the personal mental models of the namespace. subscribe_mm is per task, on the architect itself and its team group (architect/main.jsonnet).
  local architects = lib.nativeGroupName(workspace, namespace, 'architects');
  local team = lib.nativeGroupName(workspace, namespace, 'development-team');
  local personalGrants =
    egregon.grant('development-personal-policy-use', namespace, architects, [
      egregon.permission(['memorypolicies'], [personalPolicy], ['use']),
    ], principal_kind='Group') +
    egregon.grant('development-architects-personal-mm', namespace, architects, [
      egregon.permission(['personalmentalmodels', 'mentalmodelsubscriptions'], null, ['use', 'delete']),
    ], principal_kind='Group') +
    egregon.grant('development-team-personal-mm-use', namespace, team, [
      egregon.permission(['personalmentalmodels'], null, ['use']),
    ], principal_kind='Group');
  [
    egregon.memoryBank(bank, namespace, route=project.memory_routes.rerank,
                       default_reflect_profile={ namespace: namespace, name: 'low' },
                       embeddings_route=project.memory_routes.embeddings,
                       annotations={ 'argocd.argoproj.io/sync-wave': '-1' }),
    // Retained until no live MM refers to these identities; standalone callers use the bank default.
    lowProfile('default', namespace),
    projection('chat', chatFilter, ['world', 'experience', 'mental-models'], true),
    mmSources('chat', chatFilter),
    candidateProjection('chat', chatFilter),
    // Never selected for automatic injection and declares no planner: ordinary recall is direct over the cards; recall_extended gives per-channel queries.
    egregon.memoryProjection(
      bank + '-modern-web-guidance', namespace,
      bank=bank, bank_namespace=namespace, projection_name='modern-web-guidance',
      filter=modernWebGuidanceFilter, types=['mental-models'], recall=referenceCorpusRecall,
      labels={
        'app.kubernetes.io/instance': bank,
        'development.egregon.ai/reference-corpus': 'modern-web-guidance',
      },
    ),
    mmSources('modern-web-guidance', modernWebGuidanceFilter),
    candidateProjection('modern-web-guidance', modernWebGuidanceFilter),
    ordinaryPolicy('modern-web-guidance', modernWebGuidanceFilter),
  ] + [
    projection(line, [
      { tags: ['ctx:' + line, 'ctx:' + line + '/*'], match: 'any_strict' },
      { not: { tags: ['fork-policy:*', 'dispatcher:*'], match: 'any_strict' } },
    ], ['world', 'experience', 'mental-models'], true)
    for line in ['canon', 'reality']
  ] + [
    projection('project-memory', [{ tags: ['*'], match: 'any' }],
               ['world', 'experience', 'mental-models'], false),
  ] + [mmSources(p, taskMemory.acceptedFilter(p)) for p in taskMemory.branches] + [candidateProjection(p, taskMemory.acceptedFilter(p)) for p in taskMemory.branches] +
  [ordinaryPolicy(p, taskMemory.acceptedFilter(p)) for p in taskMemory.branches] +
  [personalSources, personalCandidates, personalMentalModels] + personalGrants
