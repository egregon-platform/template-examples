local config = std.parseJson(std.extVar('config'));
local egregon = import '../../../lib/egregon.libsonnet';

egregon.memoryQueue('reflect-mm-namespaced', 'reflect', 2, template_prefix=config.namespace + '-') {
  parameters: { directory: { jsonnet: { tlas: [
    { name: 'call_budget', value: '50', code: false },
  ] } } },
}
