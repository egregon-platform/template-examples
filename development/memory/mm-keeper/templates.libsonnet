local config = std.parseJson(std.extVar('config'));
local generic = import 'template.jsonnet';
local template = import '../memory-worker/template.libsonnet';

function(sandbox_image, revision=config.source.revision)
  [generic(sandbox_image=sandbox_image, revision=revision, name='mm-keeper')] + [
    template('development/memory/mm-keeper/' + kind, ['memory', 'projection'], optional_tlas=['projection'])(
      sandbox_image=sandbox_image,
      revision=revision,
      name='mm-keeper-' + kind,
    )
    for kind in ['canon', 'reality']
  ]
