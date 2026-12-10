local egregon = import '../../../lib/egregon.libsonnet';
local actor = import 'actor.libsonnet';

// Memory-controller appends memory_queue/task to the policy queue's call_budget TLA.
// The generic entry point also serves explicit Reflect and MM selection; specialized wrappers serve builds.
function(memory_queue, task, call_budget, knowledge_kind='general', sandbox='memory-workers')
  local mq = std.parseJson(memory_queue);
  local tk = std.parseJson(task);
  local selection = tk.kind == 'mental_model_selection';
  // A mental model selection searches through the existing MemoryProjections its task names (references only, no filters; the Memory-controller resolves the area of each search from the current policy), so no
  // projection is created for it. Every other operation reads through temporary projections made of the lines its task carries.
  local lines = if selection then []
  else if std.objectHas(tk, 'projections') then tk.projections else [tk.projection];
  local name = 'reflect-mm-' + std.substr(std.sha256(mq.bank.uid + '/' + tk.operation_id), 0, 16);
  local context = {
    operation_id: tk.operation_id,
    kind: tk.kind,
    bank: mq.bank,
    [if !selection && knowledge_kind != 'general' then 'knowledge_kind']: knowledge_kind,
    projections: if selection then [{ namespace: p.namespace, name: p.name, purpose: p.purpose } for p in tk.projections]
    else [{ namespace: mq.namespace, name: line.name } + { [f]: line[f] for f in ['key', 'purpose'] if std.objectHas(line, f) } for line in lines],
  };
  [
    egregon.taskLineProjection(line, mq.namespace, mq.bank, tk.operation_id)
    for line in lines
  ] + actor.researcher(name, mq.namespace, context, call_budget, queue=mq, sandbox_name=sandbox)
