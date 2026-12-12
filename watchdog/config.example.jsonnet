{
  // Existing namespace of the team to observe; this example does not own it.
  namespace: 'example-development',
  watchdog_name: 'watchdog',
  idle_seconds: 300,
  schedule: '* * * * *',
  sandbox_image: 'YOUR_EGREGON_SANDBOX_IMAGE',
  native_api: { server: 'https://YOUR_NATIVE_KCP_ENDPOINT', ca: '' },
  models: {
    watchdog: { model: 'gpt-6.1-sol', route: { kind: 'Route', namespace: 'models', name: 'your-route' }, effort: 'medium' },
  },
  source: { url: 'https://github.com/egregon-platform/template-examples.git', revision: 'main' },
}
