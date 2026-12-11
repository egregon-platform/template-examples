// Render with: jsonnet config.example.jsonnet > config.local.json
// Route/ProtocolAdapter references point to resources supplied by your installation.
local model = {
  model: 'YOUR_MODEL_ID',
  route: { kind: 'Route', namespace: 'models', name: 'your-route' },
  effort: 'low',
};
{
  namespace: 'example-development',
  project: 'my-project',
  repository: 'YOUR_GITHUB_OWNER/YOUR_REPOSITORY',
  base_branch: 'main',
  project_instructions: 'Follow the repository contribution and build instructions.',
  sandbox_image: 'YOUR_EGREGON_SANDBOX_IMAGE',
  native_api: { server: 'https://YOUR_NATIVE_KCP_ENDPOINT', ca: '' },
  creator: { namespace: 'default', name: 'admin' },
  github: {
    http: { namespace: 'integrations', name: 'github-http' },
    ssh: { namespace: 'integrations', name: 'github-ssh', public_configmap: 'github-ssh-frontend-public' },
  },
  models: { dispatcher: { model: 'YOUR_MODEL_ID', route: { kind: 'Route', namespace: 'models', name: 'your-route' }, effort: 'low' } },
  // Used only for memory handoffs: an existing development project's memory.
  memory_namespace: 'example-development',
  source: { url: 'https://github.com/egregon-platform/template-examples.git', revision: 'main' },
}
