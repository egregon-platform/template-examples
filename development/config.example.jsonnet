// Render with: jsonnet config.example.jsonnet > config.local.json
// Route/ProtocolAdapter references point to resources supplied by your installation.
// Set both Route references explicitly. Use different references per role if needed.
local openai = { kind: 'Route', namespace: 'models', name: 'your-openai-route' };
local anthropic = { kind: 'Route', namespace: 'models', name: 'your-anthropic-route' };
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
  // The model values shown are the defaults. Only the model field may be omitted.
  models: {
    chat: { route: openai, model: 'gpt-6.3-astra', effort: 'high' },
    architect: { route: openai, model: 'gpt-6.3-astra', effort: 'high' },
    implementation_lead: { route: anthropic, model: 'claude-opus-5-5', effort: 'high' },
    reviewer: { route: anthropic, model: 'claude-fable-5-2', effort: 'high' },
    dispatcher: { route: anthropic, model: 'claude-opus-5-5', effort: 'low' },
    implementer: { route: anthropic, model: 'claude-sonnet-5-5' },
    researcher: { route: anthropic, model: 'claude-sonnet-5-5', effort: 'low' },
    qa: { route: openai, model: 'gpt-6.1-sol', effort: 'medium' },
    memory: { route: anthropic, model: 'claude-sonnet-5-5' },
    reflect: { route: openai, model: 'gpt-6.1-sol' },
    reflect_researcher: { route: anthropic, model: 'claude-opus-5-5' },
    planner: { route: anthropic, model: 'claude-haiku-5-5', effort: 'low' },
  },
  memory_routes: {
    rerank: { kind: 'Route', namespace: 'models', name: 'rerank' },
    embeddings: { kind: 'ClusterRoute', name: 'embeddings' },
  },
  source: { url: 'https://github.com/egregon-platform/template-examples.git', revision: 'main' },
}
