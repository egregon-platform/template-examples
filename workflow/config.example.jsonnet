{
  namespace: 'example-workflow',
  sandbox_image: 'YOUR_EGREGON_SANDBOX_IMAGE',
  native_api: { server: 'https://YOUR_NATIVE_KCP_ENDPOINT', ca: '' },
  models: { workflow: { model: 'YOUR_MODEL_ID', route: { kind: 'Route', namespace: 'models', name: 'your-route' }, effort: 'low' } },
  source: { url: 'https://github.com/egregon-platform/template-examples.git', revision: 'main' },
}
