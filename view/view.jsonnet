local view = import 'egregon.ai/view/v1.libsonnet';
local tones = { pending: 'muted', active: 'info', done: 'success', blocked: 'danger' };
{
  inputs(params):: {
    board: view.input('', 'configmaps', {
      names: [params.configMap], representation: 'full', fields: ['/data/board.json'],
    }),
  },
  render(ctx)::
    local boards = view.entries(ctx, 'board');
    assert std.length(boards) == 1 : 'Expected the configured release-board ConfigMap';
    local entry = boards[0];
    local board = std.parseJson(entry.object.data['board.json']);
    local done = std.length([s for s in board.steps if s.state == 'done']);
    view.scene(
      ['board'],
      view.merge([
        view.node('board', board.title, {
          kind: 'Release', tone: 'info', icon: view.icon('lucide:clipboard-list'),
          resourceRef: entry.resourceRef,
          children: ['step/' + s.id for s in board.steps],
          card: view.card([
            view.line('progress', std.toString(done) + ' of ' + std.toString(std.length(board.steps)) + ' steps done'),
            view.bar('completion', done, std.length(board.steps), { label: 'Completion' }),
          ], [['progress'], ['progress', 'completion']]),
          facets: { state: std.set([s.state for s in board.steps]) },
          panel: view.panelMarkdown('How this works', 'This board is rendered from one ConfigMap. Update its data and refresh the View; the program and visual IDs remain the same.'),
        }),
      ] + [
        view.node('step/' + s.id, s.title, {
          kind: 'Step', tone: tones[s.state],
          card: view.card([
            view.line('state', s.state, { label: 'State' }),
            view.line('owner', s.owner, { label: 'Owner' }),
            view.prose('note', s.note),
          ], [['state'], ['state', 'owner', 'note']]),
          facets: { state: [s.state] },
          panel: view.panelTable(s.title, [['State', s.state], ['Owner', s.owner], ['Note', s.note]]),
        }) for s in board.steps
      ]),
      [view.edge('next/' + std.toString(i), 'step/' + board.steps[i].id, 'step/' + board.steps[i + 1].id,
        'sequence', { label: 'then', display: { directed: true, tone: 'muted' } })
        for i in std.range(0, std.length(board.steps) - 2)],
      {
        title: board.title,
        zoom: view.zoom([view.step(0, [0]), view.step(1, [1, 1])], 1),
        display: view.display([
          view.filter('state', 'State', 'state', [view.option(s, s) for s in std.set([x.state for x in board.steps])], []),
        ], 'regions', ['regions', 'tree']),
      }
    ),
}
