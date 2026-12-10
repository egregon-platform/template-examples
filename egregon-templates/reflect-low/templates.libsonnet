local project = import '../project.libsonnet';
local egregon = import '../libs/egregon.libsonnet';
local parameters = import 'parameters.libsonnet';

// Workspace-wide sources; every execution is still a namespaced TemplateRun/Agent in the bank namespace.
function(sandbox_image, revision=project.source.revision)
  local extVars = [
    { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
    { name: 'sandbox_image', value: sandbox_image, code: false },
  ];
  [
    egregon.clusterTemplate('reflect-low-namespaced',
                            path='egregon-templates/reflect-low',
                            repository_secret_ref=null,
                            parameters_schema=parameters.root,
                            ext_vars=extVars,
                            revision=revision),
    egregon.clusterTemplate('reflect-low-helper-namespaced',
                            path='egregon-templates/reflect-low/helper',
                            repository_secret_ref=null,
                            parameters_schema=parameters.helper,
                            ext_vars=extVars,
                            revision=revision),
  ]
