local egregon = import '../libs/egregon.libsonnet';

// Interactive Reflect uses distributed research; MM work has its own queue and worker.
egregon.memoryQueue('reflect-low-namespaced', 'reflect', 2) {
  parameters: { directory: { jsonnet: { tlas: [
    { name: 'call_budget', value: '50', code: false },
  ] } } },
}
