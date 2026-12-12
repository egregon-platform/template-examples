local config = std.parseJson(std.extVar('config'));
local settings = std.get(config.models, 'reflect_researcher', config.models.memory);
local egregon = import '../../../lib/egregon.libsonnet';
// One TemplateRun of this source (created by the Queue-controller for a namespaced Queue) is one temporary researcher for ONE
// external memory operation: prompts, the MemoryProjection that
// is the whole read boundary, the exact grants, and the Sandbox with its Agent. The Queue-controller sends the task to the Agent.
local workspace = std.extVar('workspace');
// The sandbox image is instance-specific: the owner of the instance sets it in the ClusterTemplate (template.jsonnet); the enqueuer's
// parameters cannot (parameters_schema allows exactly the two TLAs below).
local sandboxImage = std.extVar('sandbox_image');

// The ClusterTemplate the researcher launches through the personal invoke (egregon-customer-users/memory-worker-templates.libsonnet).
// The most helpers one research runs at once and the number of helper slots it has: each slot is one named Run.
local maxParallelHelpers = 4;
local alnum = 'abcdefghijklmnopqrstuvwxyz0123456789';
local isLabel(value) =
  std.isString(value) && std.length(value) > 0 && std.length(value) <= 63 &&
  std.member(alnum, value[0]) && std.member(alnum, value[std.length(value) - 1]) &&
  std.all([std.member(alnum + '-', ch) for ch in std.stringChars(value)]);
local nonEmpty(value) = std.isString(value) && std.length(value) > 0;
local hasKeys(value, required, optional) =
  std.isObject(value) &&
  std.all([std.objectHas(value, key) for key in required]) &&
  std.all([std.member(required + optional, key) for key in std.objectFields(value)]);
local ref(value, kind) =
  hasKeys(value, ['kind', 'name', 'uid'], ['namespace']) && value.kind == kind && nonEmpty(value.name) && nonEmpty(value.uid) &&
  (!std.objectHas(value, 'namespace') || isLabel(value.namespace));
// Jsonnet numbers are doubles. A digit run of 16 or more outside a string cannot be carried exactly: refuse it rather than round it.
// The scanner state is one number so that every step is evaluated at once (no chain of lazy fields on long texts):
// -1 inside a string, -2 after a backslash inside a string, 0..15 digits seen outside a string, 16 an unsafe run was seen.
local hasUnsafeNumber(text) =
  local step(s, ch) =
    if s == 16 then 16
    else if s == -2 then -1
    else if s == -1 then (if ch == '\\' then -2 else if ch == '"' then 0 else -1)
    else if ch == '"' then -1
    else if std.member('0123456789', ch) then (if s + 1 >= 16 then 16 else s + 1)
    else 0;
  std.foldl(step, std.stringChars(text), 0) == 16;

// The prompt is rendered once, at Run creation. Placeholders are replaced in one pass by names that are DNS-safe, so a value
// can never contain another placeholder; data of the task is appended after, as JSON strings, never substituted into text.
local fill(text, values) = std.foldl(function(t, key) std.strReplace(t, '@' + key + '@', values[key]), std.objectFields(values), text);

function(memory_queue, task, sandbox='memory-workers')
  assert std.startsWith(workspace, 'root:') : 'workspace must be the injected root:<tenant slug> path';
  assert nonEmpty(sandboxImage) : 'extVar sandbox_image must be a non-empty image reference';
  assert !hasUnsafeNumber(memory_queue) && !hasUnsafeNumber(task) :
         'memory_queue/task carry an integer of 16 or more digits outside a string; Jsonnet numbers are doubles and cannot carry it exactly';
  local mq = std.parseJson(memory_queue);
  local tk = std.parseJson(task);
  assert hasKeys(mq, ['namespace', 'bank', 'queue', 'mcp'], []) :
         'memory_queue must be {namespace, bank, queue, mcp} and nothing else';
  assert isLabel(mq.namespace) : 'memory_queue.namespace must be a DNS label of 1..63 characters';
  assert hasKeys(mq.bank, ['namespace', 'name', 'uid'], []) && isLabel(mq.bank.namespace) && nonEmpty(mq.bank.name) && nonEmpty(mq.bank.uid) :
         'memory_queue.bank must be {namespace, name, uid}';
  assert ref(mq.queue, 'Queue') : 'memory_queue.queue must be {kind: Queue, namespace?, name, uid}: this template is the namespaced worker';
  assert ref(mq.mcp, 'Mcp') && std.objectHas(mq.mcp, 'namespace') : 'memory_queue.mcp must be {kind: Mcp, namespace, name, uid}: this template is the namespaced worker';
  // A TemplateRun owns only namespaced outputs of its own namespace: the Queue, its Mcp, the bank and every output are in one namespace.
  assert mq.bank.namespace == mq.namespace : 'memory_queue.bank.namespace (' + mq.bank.namespace + ') must equal memory_queue.namespace (' + mq.namespace + ')';
  assert mq.mcp.namespace == mq.namespace : 'memory_queue.mcp.namespace (' + mq.mcp.namespace + ') must equal memory_queue.namespace (' + mq.namespace + ')';
  assert std.get(mq.queue, 'namespace', mq.namespace) == mq.namespace : 'memory_queue.queue.namespace must equal memory_queue.namespace (' + mq.namespace + ')';
  // `projection` is the single-line form of work admitted before multi-line scopes; new work carries `projections`.
  assert hasKeys(tk, ['operation_id', 'kind'], ['projection', 'projections']) && (std.objectHas(tk, 'projection') != std.objectHas(tk, 'projections')) :
         'task must be {operation_id, kind, projections} (legacy: projection instead of projections) and nothing else';
  assert nonEmpty(tk.operation_id) : 'task.operation_id must be a non-empty string';
  assert std.member(['reflect', 'mental_model_build'], tk.kind) : 'task.kind must be reflect or mental_model_build';
  local lines = if std.objectHas(tk, 'projections') then tk.projections else [tk.projection];
  assert std.length(lines) > 0 : 'task.projections must not be empty';
  assert std.all([
    hasKeys(line, ['name', 'filter', 'types'], ['planner', 'recall', 'key', 'purpose']) &&
    isLabel(line.name) && std.isArray(line.filter) && std.length(line.filter) > 0 &&
    (line.types == null || (std.isArray(line.types) && std.length(line.types) > 0 &&
                            std.all([std.member(['world', 'experience', 'observation', 'mental-models'], t) for t in line.types])))
    for line in lines
  ]) : 'every projection of the task must be {name (DNS label), filter (non-empty array), types (null or a non-empty list of world, experience, observation, mental-models), planner?, recall?, key?, purpose?}';
  local slug = std.substr(workspace, 5, std.length(workspace) - 5);
  assert isLabel(slug) && !std.member(slug, '--') : 'tenant slug must be a DNS label without --';
  assert std.length(slug) + std.length(mq.namespace) <= 51 : 'tenant slug + namespace exceed the execution namespace limit';
  local namespace = mq.namespace;
  local base = 'reflect-' + std.substr(std.sha256(mq.bank.uid + '/' + tk.operation_id), 0, 16);
  // See services/egregon/core/agentprincipal: the principal of an Agent is known before CREATE, by names alone.
  local principal = egregon.principal(workspace, namespace, base);
  local slots = std.range(1, maxParallelHelpers);
  local helperRun(k) = base + '-h' + k;
  local deployment = (importstr 'prompts/deployment.md') % {
    operation_id: std.manifestJsonMinified(tk.operation_id),
    kind: std.manifestJsonMinified(tk.kind),
    projections: std.join(', ', [namespace + '/' + line.name + (if std.objectHas(line, 'key') then ' (' + line.key + ', ' + std.get(line, 'purpose', '') + ')' else '') for line in lines]),
    read_functions: 'all read functions',
    queue: std.manifestJsonMinified(namespace + '/' + mq.queue.name),
    queue_uid: mq.queue.uid,
    mcp: std.manifestJsonMinified(namespace + '/' + mq.mcp.name),
  };

  [
    // Wave -2: everything the agent reads or is authorized by before its first model call.
    egregon.promptConfig(base + '-prompts', namespace, base, {
      '00-role': importstr 'prompts/role.md',
      '10-cli': fill(importstr 'prompts/cli.md', {
        BANK_NS: mq.bank.namespace,
        BANK: mq.bank.name,
        BANK_UID: mq.bank.uid,
        PROJECTION_NS: namespace,
        PROJECTION: lines[0].name,
        PROJECTIONS: std.join('\n', ['    ' + namespace + '/' + line.name for line in lines]),
        MCP_NS: namespace,
        MCP: mq.mcp.name,
        MCP_UID: mq.mcp.uid,
        AGENT: base,
        SANDBOX: sandbox,
        HELPER_TEMPLATE: (config.namespace + '-' + 'reflect-helper-namespaced'),
        MAX_HELPERS: std.toString(maxParallelHelpers),
        SLOT_TABLE: std.join('\n', ['    slot ' + k + ': Run/Agent ' + helperRun(k) for k in slots]),
      }),
      '20-deployment': deployment,
    }, annotations={ 'egregon.ai/memory-operation-id': tk.operation_id }),
    // The whole read boundary of this research, one projection per frozen line. Copied verbatim from the task: no other path reads the bank.
  ] + [
    egregon.taskLineProjection(line, namespace, mq.bank, tk.operation_id)
    for line in lines
  ] + egregon.grant(base + '-bank',
                    namespace,
                    principal,
                    // Read tools and submit_result of THIS bank only, on its two children; the verb is the tool name (AuthServer: Envelope.verb on the recipient).
                    egregon.memoryPermissions(mq.bank, ['get', 'submit_result', 'recall', 'read_mental_model', 'evidence_expand', 'list_memories', 'list_mental_models', 'memory_processing_status'])) + egregon.grant(base + '-run', namespace, principal, [
    egregon.permission(['memoryprojections'], [line.name for line in lines], ['get', 'use']),
    egregon.permission(['agents'], [base], ['get', 'Complete', 'Wait']),
    egregon.permission(['mcps'], [mq.mcp.name], ['get', 'finish_replies']),
    egregon.permission(['agents'], [helperRun(k) for k in slots], ['get', 'message']),
    egregon.permission(['agentsgroups'], [helperRun(k) + '-workers' for k in slots], ['subscribe']),
    // AuthServer asks create for the planned Run without its name, so a resourceNames rule cannot match it.
    egregon.permission(['templateruns'], null, ['create']),
    egregon.permission(['templateruns'], [helperRun(k) for k in slots], ['get', 'delete']),
  ]) + egregon.agent(
    base,
    namespace,
    model=std.get(settings, 'model', 'claude-opus-5-5'),
    // The Route that serves the model; the Workspace owner creates it, the template never does.
    route=settings.route,
    effort='low',
    default_bucket={ kind: 'ClusterBucket', name: 'files' },
    autostart=false,
    complete_protection={ enabled: true },
    prompts_selectors={
      '10-researcher': egregon.promptSelector(namespace, base),
    },
    sandbox_name=sandbox,
    wave=0,
    annotations={ 'egregon.ai/memory-operation-id': tk.operation_id },
    // The worker label joins the AgentsGroup memory-workers (Workspace entry right), the role label reflect-researchers
    // (get of the helper ClusterTemplate): see infra/argo/egregon-customer-users/memory-worker-access.libsonnet.
    labels={
      'queue-input': 'reflect',
      'app.kubernetes.io/instance': base,
      'memory.egregon.ai/worker': 'true',
      'memory.egregon.ai/role': 'reflect-researcher',
    },
  )
