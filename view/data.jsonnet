// Seed input maintained separately from the View Run.
local config = std.parseJson(std.extVar('config'));
{
  apiVersion: 'v1',
  kind: 'ConfigMap',
  metadata: { name: 'release-board', namespace: config.namespace },
  data: { 'board.json': std.manifestJson({
    title: 'Example release',
    steps: [
      { id: 'prepare', title: 'Prepare', state: 'done', owner: 'Author', note: 'Scope and inputs are ready.' },
      { id: 'review', title: 'Review', state: 'active', owner: 'Reviewer', note: 'Check the proposed result.' },
      { id: 'deliver', title: 'Deliver', state: 'pending', owner: 'Publisher', note: 'Publish after review.' },
    ],
  }) },
}
