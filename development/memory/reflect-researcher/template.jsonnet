local config = std.parseJson(std.extVar('config'));
local egregon = import '../../../lib/egregon.libsonnet';
// Register in the customer kcp Workspace. Git credentials stay in a Secret of that Workspace.
// sandbox_image is instance-specific and mandatory: the instance owner sets it here, in the ClusterTemplate's own Jsonnet
// extVars, which the enqueuer's parameters_schema does not let a Run override. The researcher's model and route are fixed in main.jsonnet.

function(sandbox_image, revision=config.source.revision, repository_secret_namespace='default', repository_secret_name=null, name='reflect-researcher-namespaced')
  // The two TLAs are produced by the Memory-controller (one producer) as JSON text; each is required exactly once.


  egregon.clusterTemplate(config.namespace + '-' + (name),
                          repository_secret_ref={ namespace: repository_secret_namespace, name: repository_secret_name },
                          parameters_schema=egregon.parameters({
                            memory_queue: { type: 'string', minLength: 2, maxLength: 16384 },
                            task: { type: 'string', minLength: 2, maxLength: 262144 },
                            sandbox: { type: 'string', minLength: 1, default: 'memory-workers', description: 'Existing Sandbox in the worker namespace; helpers inherit this choice.' },
                          }, optional=['sandbox']),
                          revision=revision,
                          path='development/memory/reflect-researcher',
                          ext_vars=[
                            { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
                            { name: 'sandbox_image', value: sandbox_image, code: false },
                          ],
                          annotations={
                            'egregon.ai/display-name': 'Memory researcher (Reflect, first Mental Model build)',
                          },
                          configuration=config,
                          repo_url=config.source.url)
