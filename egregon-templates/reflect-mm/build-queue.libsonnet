local project = import '../project.libsonnet';
// A policy selects the build worker directly; no ReflectProfile is involved.
local queue = import 'queue.libsonnet';

function(knowledge_kind)
  assert std.member(['canon', 'reality'], knowledge_kind) : 'unknown MM knowledge kind: ' + knowledge_kind;
  queue { template_ref: { kind: 'ClusterTemplate', name: project.memoryTemplate('reflect-mm-' + knowledge_kind + '-namespaced') } }
