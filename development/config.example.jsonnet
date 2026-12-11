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
  models: { [role]: model for role in [
    'chat',
    'architect',
    'implementation_lead',
    'reviewer',
    'dispatcher',
    'implementer',
    'researcher',
    'qa',
    'memory',
    'planner',
  ] },
  memory_routes: {
    rerank: { kind: 'Route', namespace: 'models', name: 'rerank' },
    embeddings: { kind: 'ClusterRoute', name: 'embeddings' },
  },
  source: { url: 'https://github.com/egregon-platform/template-examples.git', revision: 'main' },
}
