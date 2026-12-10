local worker = import '../../../memory-worker/worker.libsonnet';
local stage = std.extVar('stage');
local roles = {
  extraction: importstr 'prompts/extraction.md',
};

function(memory_queue, task, sandbox='memory-workers')
  assert stage == 'extraction' : 'stage must name a chat policy stage';
  [
    if object.kind == 'ConfigMap' && std.objectHas(object.metadata.labels, 'egregon.ai/prompts-for') then object {
      data+: {
        '01-transport': importstr 'prompts/transport.md',
        '02-constraints': importstr 'prompts/constraints.md',
        '03-no-memory-feedback': importstr 'prompts/no-memory-feedback.md',
      },
    } else object
    for object in worker({ short: 'chat-' + stage, input: stage, role: roles[stage] }, memory_queue, std.parseJson(task), sandbox=sandbox)
  ]
