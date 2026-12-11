// Register one example's source; launch the resulting Template through its invoke MCP.
// config.json contains public settings only. Workspace is injected by the renderer at launch.
function(example, config)
  local p = std.parseJson(config);
  {
    apiVersion: 'egregon.ai/v1alpha1',
    kind: 'ClusterTemplate',
    metadata: {
      name: p.namespace + '-' + example + '-setup',
      annotations: { 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Example — ' + example },
    },
    spec: {
      parameters_schema: { type: 'object', additionalProperties: false },
      source: {
        repoURL: std.get(std.get(p, 'source', {}), 'url', 'https://github.com/egregon-platform/template-examples.git'),
        targetRevision: std.get(std.get(p, 'source', {}), 'revision', 'main'),
        path: example,
        directory: { include: 'main.jsonnet', jsonnet: { extVars: [
          { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
          { name: 'app_name', value: '$EGREGON_TEMPLATE_APP_NAME', code: false },
          { name: 'config', value: config, code: false },
        ] } },
      },
    },
  }
