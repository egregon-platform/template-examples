local project = import '../project.libsonnet';
local egregon = import '../libs/egregon.libsonnet';
local parameters = import '../reflect-low/parameters.libsonnet';

function(sandbox_image, revision=project.source.revision)
  [egregon.clusterTemplate('reflect-mm' + (if kind == 'general' then '' else '-' + kind) + '-namespaced',
                           path='egregon-templates/reflect-mm' + (if kind == 'general' then '' else '/' + kind),
                           repository_secret_ref=null,
                           parameters_schema=parameters.root,
                           ext_vars=[
                             { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
                             { name: 'sandbox_image', value: sandbox_image, code: false },
                           ],
                           revision=revision)
   for kind in ['general', 'canon', 'reality']]
