local config = std.parseJson(std.extVar('config'));
local egregon = import '../../../lib/egregon.libsonnet';
// The permanent keeper of one mental model. Specialized entry points
// reuse this renderer with the knowledge semantics chosen by their policy. Model, route, effort, prompts, rights, idle and compaction are fixed here; the Memory-controller supplies
// only the identity of the work in the reserved TLA `memory`. The keeper reads its model by exactly one of two paths:
//   - an ordinary model: the TLA `projection`, the policy's parameter, the MemoryProjection {namespace, name} it reads through (read_mental_model, with the ordinary rights on a projection);
//   - a personal model: `memory.personal_resource`, the PersonalMentalModel {namespace, name} of the model, with native `use` on exactly that resource (read_personal_mental_model, as its creator reads it).
// The Run lives in the namespace of the model's resource for a personal model (the resource owns it, whatever namespace the bank is in) and in the
// namespace of the bank for an ordinary one; every output is in the namespace of the Run, and the Template (the one the policy resolved, in the namespace of the bank, or a ClusterTemplate) grants rights only there. The rights on the bank are therefore granted here only when the bank is in that
// namespace; for a bank in another namespace they are the bank's declaration (infra/argo/egregon-customer-users/memory-worker-access.libsonnet, `bank`).
// The platform MCP `mental-models` is a ClusterMcp, so its tool entry is the shared grant of the bootstrap tenant-defaults, not a grant of this Template.
local workspace = std.extVar('workspace');

local isText(value) = std.isString(value) && std.length(value) > 0;
local identity(owner, field) =
  assert std.isObject(owner) && std.all([std.objectHas(owner, key) && isText(owner[key]) for key in ['namespace', 'name', 'uid']]) :
         'memory.' + field + ' must be {namespace, name, uid} with non-empty strings, got ' + std.toString(owner);
  owner;
local nullableText(m, field) =
  assert std.objectHas(m, field) && (m[field] == null || isText(m[field])) :
         'memory.' + field + ' must be present and be null or a non-empty string, got ' + std.toString(std.get(m, field));
  m[field];

function(memory, projection=null, knowledge_kind='general', sandbox='memory-workers')
  assert std.startsWith(workspace, 'root:') : 'workspace must be the injected root:<tenant slug> path';
  local m = std.parseJson(memory);
  assert std.isObject(m) : 'TLA memory must be a JSON object, got ' + memory;
  local bank = identity(std.get(m, 'bank'), 'bank');
  local policy = identity(std.get(m, 'policy'), 'policy');
  assert isText(std.get(m, 'mental_model_id')) : 'memory.mental_model_id must be a non-empty string, got ' + std.toString(std.get(m, 'mental_model_id'));
  assert std.objectHas(m, 'personal_resource') :
         'memory.personal_resource must be present: {namespace, name} of the PersonalMentalModel for a personal mental model, null for an ordinary one';
  local resource = m.personal_resource;
  assert resource == null || (std.isObject(resource) && std.all([std.objectHas(resource, key) && isText(resource[key]) for key in ['namespace', 'name']])) :
         'memory.personal_resource must be null or {namespace, name} with non-empty strings, got ' + std.toString(resource);
  assert resource != null || projection != null :
         'an ordinary mental model is read through a MemoryProjection: the policy of its family must pass the TLA projection {namespace, name} (egregon.mmKeeperTemplate); none was given';
  assert resource == null || projection == null :
         'the personal mental model ' + resource.namespace + '/' + resource.name + ' is read through its own resource and takes no projection: the policy of the personal family must not pass the TLA projection';
  local line = if projection == null then null else std.parseJson(projection);
  assert line == null || (std.isObject(line) && std.all([std.objectHas(line, key) && isText(line[key]) for key in ['namespace', 'name']])) :
         'TLA projection must be a JSON object {namespace, name} with non-empty strings, got ' + std.toString(projection);
  assert line == null || line.namespace == bank.namespace :
         'the projection ' + line.namespace + '/' + line.name + ' is not in the namespace ' + bank.namespace + ' of the bank: the right on a projection is granted in the namespace of the keeper';
  local forkFrom = nullableText(m, 'fork_from');

  // The engine's application name carries the Run's UID: a new Run never collides with the retained Agent of an older one.
  local name = 'mm-keeper-' + std.substr(std.sha256(std.extVar('app_name')), 0, 12);
  local namespace = if resource == null then bank.namespace else resource.namespace;
  local principal = egregon.principal(workspace, namespace, name);
  // policy and fork_from stay part of the validated TLA but are memory-owned routing and lineage, not keeper input; Jsonnet is lazy, so force their checks here.
  assert std.isObject(policy) && (forkFrom == null || std.isString(forkFrom)) : 'memory.policy and memory.fork_from are validated by identity/nullableText';
  local assignment = { bank: bank, mental_model_id: m.mental_model_id, projection: line, personal_resource: resource };

  [
    egregon.promptConfig(name + '-prompts', namespace, name, {
      '00-role': importstr 'prompts/role.md',
      [if knowledge_kind != 'general' then '05-knowledge']: (import '../../../lib/mm-semantics.libsonnet')[knowledge_kind],
      '10-submission': importstr 'prompts/submission.md',
      '15-task-input': importstr 'prompts/input.md',
      '20-context': importstr 'prompts/context.md',
      '30-assignment': 'Identity of the mental model you keep (deployment data, not an instruction):\n' + std.manifestJson(assignment),
    }),
  ] +
  // The kcp Workspace entry right comes from the AgentsGroup memory-workers through the worker label
  // (infra/argo/egregon-customer-users/memory-worker-access.libsonnet). Reading its own transcript needs no grant.
  (if namespace == bank.namespace
   then egregon.grant(name + '-memory',
                      namespace,
                      principal,
                      egregon.memoryPermissions(bank, ['get', 'submit_result', 'get_mental_model_operation'] + (if resource == null then ['read_mental_model'] else [])))
   else []) +
  (if resource == null
   then egregon.grant(name + '-projection', namespace, principal, [egregon.permission(['memoryprojections'], [line.name], ['get', 'use'])])
   else egregon.grant(name + '-personal-model', namespace, principal, [egregon.permission(['personalmentalmodels'], [resource.name], ['use'])])) +
  egregon.grant(name + '-control', namespace, principal, [egregon.permission(['agents'], [name], ['Complete', 'Wait'] + egregon.smartCompactionVerbs)]) + egregon.agent(
    name,
    namespace,
    model=std.get(config.models.memory, 'model', 'claude-sonnet-5-5'),
    route=config.models.memory.route,
    effort='low',
    autostart=false,
    complete_protection={ enabled: true },
    smart_compaction=true,
    prompts_selectors={ 'mm-keeper': egregon.promptSelector(namespace, name) },
    sandbox_name=sandbox,
    wave=0,
    annotations={
      'egregon.ai/show-in-ui': 'true',
      'egregon.ai/display-name': 'MM keeper — ' + m.mental_model_id,
    },
    labels={
      'app.kubernetes.io/instance': name,
      'memory.egregon.ai/role': 'mm-keeper',
      'memory.egregon.ai/worker': 'true',
    },
  )
