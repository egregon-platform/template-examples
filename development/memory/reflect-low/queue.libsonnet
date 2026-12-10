local config = std.parseJson(std.extVar('config'));
local egregon = import '../../../lib/egregon.libsonnet';

// Interactive Reflect uses distributed research; MM work has its own queue and worker.
egregon.memoryQueue('reflect-low-namespaced', 'reflect', 2, template_prefix=config.namespace + '-') {
  parameters: { directory: { jsonnet: { tlas: [
    { name: 'call_budget', value: '50', code: false },
  ] } } },
}
