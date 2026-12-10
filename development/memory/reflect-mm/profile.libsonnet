local egregon = import '../../../lib/egregon.libsonnet';

function(name, namespace, wave=null, call_budget=50)
  local queue = (import 'queue.libsonnet') {
    parameters: { directory: { jsonnet: { tlas: [
      { name: 'call_budget', value: std.toString(call_budget), code: false },
    ] } } },
  };
  egregon.reflectProfile(name, namespace, reflect={ queue: queue }, wave=wave)
