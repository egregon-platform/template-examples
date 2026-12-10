local config = std.parseJson(std.extVar('config'));
// A policy selects the build worker directly; no ReflectProfile is involved.
local queue = import 'queue.libsonnet';

function(knowledge_kind)
  assert std.member(['canon', 'reality'], knowledge_kind) : 'unknown MM knowledge kind: ' + knowledge_kind;
  queue { template_ref: { kind: 'ClusterTemplate', name: (config.namespace + '-' + 'reflect-mm-' + knowledge_kind + '-namespaced') } }
