local build = import '../main.jsonnet';

function(memory_queue, task, call_budget, sandbox='memory-workers')
  build(memory_queue, task, call_budget, knowledge_kind='reality', sandbox=sandbox)
