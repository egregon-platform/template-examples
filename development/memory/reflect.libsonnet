local config = std.parseJson(std.extVar('config'));
local egregon = import '../../lib/egregon.libsonnet';
local parameters = import 'reflect-low/parameters.libsonnet';
local profile = import 'reflect-low/profile.libsonnet';
local mmProfile = import 'reflect-mm/profile.libsonnet';
local extVars = [
  { name: 'workspace', value: '$EGREGON_TEMPLATE_WORKSPACE', code: false },
  { name: 'sandbox_image', value: config.sandbox_image, code: false },
];

// Named development sources remain available; the profile uses the same implementation's shared sources for cross-namespace banks.
function(namespace)
  [
    egregon.template('low',
                     namespace,
                     path='development/memory/reflect-low',
                     repository_secret_name=null,
                     parameters_schema=parameters.root,
                     ext_vars=extVars,
                     annotations={ 'egregon.ai/display-name': 'Reflect low — distributed research' },
                     configuration=config,
                     revision=config.source.revision,
                     repo_url=config.source.url),
    egregon.template('low-helper',
                     namespace,
                     path='development/memory/reflect-low/helper',
                     repository_secret_name=null,
                     parameters_schema=parameters.helper,
                     ext_vars=extVars,
                     configuration=config,
                     revision=config.source.revision,
                     repo_url=config.source.url),
    profile('low', namespace),
    // Shared by every MM selector (accepted and task policies): a distinct profile UID derives a queue family
    // separate from interactive low, so background selectors cannot occupy its worker slots.
    mmProfile('mm', namespace),
    mmProfile('mm-selector', namespace, call_budget=10),
  ]
