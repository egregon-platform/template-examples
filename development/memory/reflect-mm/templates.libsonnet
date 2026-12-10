local config = std.parseJson(std.extVar('config'));
local egregon = import '../../../lib/egregon.libsonnet';
local parameters = import '../reflect-low/parameters.libsonnet';

function(sandbox_image, revision=config.source.revision)
  [
    egregon.clusterTemplate(config.namespace + '-' + ('reflect-mm' + (if kind == 'general' then '' else '-' + kind) + '-namespaced'),
                            path='development/memory/reflect-mm' + (if kind == 'general' then '' else '/' + kind),
                            repository_secret_ref=null,
                            parameters_schema=parameters.root,
                            ext_vars=[
                              { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
                              { name: 'sandbox_image', value: sandbox_image, code: false },
                            ],
                            revision=revision,
                            configuration=config,
                            repo_url=config.source.url)
    for kind in ['general', 'canon', 'reality']
  ]
