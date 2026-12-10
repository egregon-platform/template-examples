// The upstream bootstrap repository owns these schemas and parameter contracts.
local adapters = import '../egregon-templates/libs/consumer-adapters.libsonnet';
function(namespace)
  [adapters.template(source, namespace, 0) for source in ['envoy-bearer', 'sshpiper-fixed-upstream']]
