local keeper = import '../main.jsonnet';

function(memory, projection=null, sandbox='memory-workers')
  keeper(memory, projection, knowledge_kind='reality', sandbox=sandbox)
