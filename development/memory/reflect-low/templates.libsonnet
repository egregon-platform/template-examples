local config = std.parseJson(std.extVar('config'));
local egregon = import '../../../lib/egregon.libsonnet';
local parameters = import 'parameters.libsonnet';

// Workspace-wide sources; every execution is still a namespaced TemplateRun/Agent in the bank namespace.
function(sandbox_image, revision=config.source.revision)
  local extVars = [
    { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
    { name: 'sandbox_image', value: sandbox_image, code: false },
  ];
  [
    egregon.clusterTemplate(config.namespace + '-' + ('reflect-low-namespaced'),
                            path='development/memory/reflect-low',
                            repository_secret_ref=null,
                            parameters_schema=parameters.root,
                            ext_vars=extVars,
                            revision=revision,
                            configuration=config,
                            repo_url=config.source.url),
    egregon.clusterTemplate(config.namespace + '-' + ('reflect-low-helper-namespaced'),
                            path='development/memory/reflect-low/helper',
                            repository_secret_ref=null,
                            parameters_schema=parameters.helper,
                            ext_vars=extVars,
                            revision=revision,
                            configuration=config,
                            repo_url=config.source.url),
  ]
