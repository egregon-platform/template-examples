local project = import '../project.libsonnet';
local generic = import 'template.jsonnet';
local template = import '../memory-worker/template.libsonnet';

function(sandbox_image, revision=project.source.revision)
  [generic(sandbox_image=sandbox_image, revision=revision, name='mm-keeper')] + [
    template('mm-keeper/' + kind, ['memory', 'projection'], optional_tlas=['projection'])(
      sandbox_image=sandbox_image,
      revision=revision,
      name='mm-keeper-' + kind,
    )
    for kind in ['canon', 'reality']
  ]
