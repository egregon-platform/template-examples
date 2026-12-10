local config = std.parseJson(std.extVar('config'));
local egregon = import '../../../lib/egregon.libsonnet';
// Register in the customer kcp Workspace next to reflect-researcher. Git credentials stay in a Secret of that Workspace.
// sandbox_image is instance-specific and mandatory: the instance owner sets it here, in the ClusterTemplate's own Jsonnet
// extVars, which the caller's parameters_schema does not let a Run override. The helper's model and route are fixed in main.jsonnet.

function(sandbox_image, revision=config.source.revision, repository_secret_namespace='default', repository_secret_name=null, name='reflect-helper-namespaced')
  // The caller is the researcher's Agent; namespace is the namespace of the TemplateRun and of the caller. Every argument is required exactly once; their order is the caller's.

  egregon.clusterTemplate(config.namespace + '-' + (name),
                          repository_secret_ref={ namespace: repository_secret_namespace, name: repository_secret_name },
                          parameters_schema=egregon.parameters({
                            namespace: {
                              type: 'string',
                              minLength: 1,
                              maxLength: 63,
                              pattern: '^[a-z0-9]([-a-z0-9]*[a-z0-9])?$',
                            },
                            parent_name: { type: 'string', pattern: '^reflect-[0-9a-f]{16}$' },
                            slot: { type: 'string', pattern: '^([1-9]|1[0-6])$' },
                            sandbox: { type: 'string', minLength: 1, default: 'memory-workers', description: 'Existing Sandbox in the helper namespace; inherited from its parent.' },
                          }, optional=['sandbox']),
                          revision=revision,
                          path='development/memory/reflect-helper',
                          ext_vars=[
                            { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
                            { name: 'sandbox_image', value: sandbox_image, code: false },
                          ],
                          annotations={
                            'egregon.ai/display-name': 'Memory researcher helper (part analysis)',
                          },
                          configuration=config,
                          repo_url=config.source.url)
