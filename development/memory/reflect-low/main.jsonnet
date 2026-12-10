local egregon = import '../../../lib/egregon.libsonnet';
local actor = import 'actor.libsonnet';

// Memory-controller appends memory_queue/task to the profile's call_budget TLA.
function(memory_queue, task, call_budget, sandbox='memory-workers')
  local mq = std.parseJson(memory_queue);
  local tk = std.parseJson(task);
  // The legacy single `projection` is still decoded for already admitted work.
  local lines = if std.objectHas(tk, 'projections') then tk.projections else [tk.projection];
  local name = 'reflect-low-' + std.substr(std.sha256(mq.bank.uid + '/' + tk.operation_id), 0, 16);
  local context = {
    operation_id: tk.operation_id,
    kind: tk.kind,
    bank: mq.bank,
    projections: [{ namespace: mq.namespace, name: line.name } + { [f]: line[f] for f in ['key', 'purpose'] if std.objectHas(line, f) } for line in lines],
  };
  [
    egregon.taskLineProjection(line, mq.namespace, mq.bank, tk.operation_id)
    for line in lines
  ] + actor.researcher(name, mq.namespace, context, call_budget, queue=mq, sandbox_name=sandbox)
