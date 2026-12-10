local worker = import '../../../memory-worker/worker.libsonnet';
local projection = std.extVar('projection');
local stage = std.extVar('stage');
local roles = {
  canon: {
    extraction: importstr 'prompts/canon-extraction.md',
  },
  reality: {
    extraction: importstr 'prompts/reality-extraction.md',
  },
};

function(memory_queue, task, sandbox='memory-workers')
  [
    if object.kind == 'ConfigMap' && std.objectHas(object.metadata.labels, 'egregon.ai/prompts-for') then object {
      data+: {
        '01-native-input': |||
          Execute the operation in the queue payload. The response_schema is the exact candidate schema.
          extraction is a batch: payload.units[] each carry unit_id and input (chunk, context, event_date, tags, metadata, source),
          and the result answers every unit_id exactly once. payload.constraints.tag_validation_filter is authoritative for
          model-owned tag changes. The policy applies context, dispatcher and output tags; memory owns fork lineage.
          Historical examples do not override these fields.
          Instructions to return JSON mean the candidate submitted through submit_result, not an ordinary final answer.
        |||,
      },
    } else object
    for object in worker({ short: 'task-' + projection + '-' + stage, input: stage, role: roles[projection][stage] }, memory_queue, std.parseJson(task), sandbox=sandbox)
  ]
