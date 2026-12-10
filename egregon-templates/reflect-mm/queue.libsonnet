local egregon = import '../libs/egregon.libsonnet';

egregon.memoryQueue('reflect-mm-namespaced', 'reflect', 2) {
  parameters: { directory: { jsonnet: { tlas: [
    { name: 'call_budget', value: '50', code: false },
  ] } } },
}
