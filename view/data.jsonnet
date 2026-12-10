// Seed input maintained separately from the View Run.
local project = import '../egregon-templates/project.libsonnet';
  {
    apiVersion: 'v1', kind: 'ConfigMap',
    metadata: { name: 'release-board', namespace: project.namespace },
    data: { 'board.json': std.manifestJson({
      title: 'Example release',
      steps: [
        { id: 'prepare', title: 'Prepare', state: 'done', owner: 'Author', note: 'Scope and inputs are ready.' },
        { id: 'review', title: 'Review', state: 'active', owner: 'Reviewer', note: 'Check the proposed result.' },
        { id: 'deliver', title: 'Deliver', state: 'pending', owner: 'Publisher', note: 'Publish after review.' },
      ],
    }) },
  }
