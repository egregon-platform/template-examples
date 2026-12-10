local egregon = import '../../../lib/egregon.libsonnet';
local text = { type: 'string', minLength: 1 };
local calls = { type: 'string', pattern: '^[1-9][0-9]*$' };
local sandbox = text { default: 'memory-workers', description: 'Existing Sandbox in the worker namespace; helpers inherit this choice.' };
{
  root: egregon.parameters({ memory_queue: text, task: text, call_budget: calls, sandbox: sandbox }, optional=['sandbox']),
  helper: egregon.parameters({
    namespace: text,
    parent_name: text,
    slot: { type: 'string', enum: ['1', '2', '3', '4'] },
    research_context: text,
    call_budget: calls,
    assignment: text,
    sandbox: sandbox,
  }, optional=['sandbox']),
}
