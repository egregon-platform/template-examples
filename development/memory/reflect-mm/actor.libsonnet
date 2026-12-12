local config = std.parseJson(std.extVar('config'));
local settings = std.get(config.models, 'reflect', config.models.memory);
local egregon = import '../../../lib/egregon.libsonnet';
local helper = import '../reflect-low/actor.libsonnet';
local fill(text, values) = std.foldl(function(t, key) std.strReplace(t, '@' + key + '@', values[key]), std.objectFields(values), text);
{
  researcher(name, namespace, context, call_budget, queue, sandbox_name='memory-workers')::
    local principal = egregon.principal(std.extVar('workspace'), namespace, name);
    local lines = context.projections;
    local selection = context.kind == 'mental_model_selection';
    // The projection a selector's searches are bound to: the candidate projection of its policy. The others the task names are the areas the Memory-controller searches in for it.
    local candidate = if selection then [p for p in lines if p.purpose == 'candidate_projection'][0] else null;
    local projectionNamespaces = std.set([p.namespace for p in lines]);
    // A selector searches with recall_extended only (the bank's tool entry); every other operation reads through the verbs below.
    local readVerbs = if selection then ['recall_extended']
    else ['recall', 'read_mental_model', 'evidence_expand', 'list_memories', 'list_mental_models', 'memory_processing_status'];
    local bankValues = { BANK_NS: context.bank.namespace, BANK: context.bank.name, BANK_UID: context.bank.uid };
    local sandbox = sandbox_name;
    local children = if selection then [] else [helper.childName(name, std.toString(slot)) for slot in std.range(1, 4)];
    local helperValues = {
      NAMESPACE: namespace,
      SANDBOX: sandbox,
      AGENT: name,
      CONTEXT: std.manifestJson(context),
      SLOT_TABLE: std.join('\n', ['slot ' + slot + ': ' + helper.childName(name, std.toString(slot)) for slot in std.range(1, 4)]),
    };
    [
      egregon.promptConfig(name + '-prompts', namespace, name, {
        '00-role': if selection then importstr 'prompts/selector.md' else importstr 'prompts/role.md',
        [if !selection && std.get(context, 'knowledge_kind', 'general') != 'general' then '05-knowledge']: (import '../../../lib/mm-semantics.libsonnet')[context.knowledge_kind],
        '25-submission': importstr 'prompts/submission.md',
        [if !selection then '22-delegation']: fill(importstr 'prompts/delegation.md', bankValues {
          PROJECTION_NS: lines[0].namespace,
          HELPERS: fill((importstr '../reflect-low/prompts/helpers.md') % { namespace: config.namespace }, helperValues),
        }),
        '20-cli': fill(importstr 'prompts/cli.md', bankValues {
          READING: if selection then fill(importstr 'prompts/selector-reading.md', bankValues {
            CANDIDATE_NS: candidate.namespace,
            CANDIDATE: candidate.name,
          })
          else fill(importstr 'prompts/reading.md', bankValues {
            PROJECTION_NS: lines[0].namespace,
            PROJECTIONS: std.join('\n', [
              '- ' + line.namespace + '/' + line.name + ' — ' + std.get(line, 'purpose', '')
              for line in lines
            ]),
            READ_METHOD: fill(importstr 'prompts/recall.md', bankValues { PROJECTION_NS: lines[0].namespace }),
            READ_VERBS: importstr '../reflect-low/prompts/read-verbs.md',
          }),
        }),
        '30-assignment-context': 'Deployment data:\n' + std.manifestJson({
          call_budget: std.parseInt(call_budget),
          research_context: context,
        }),
      } + (if selection then {} else { '15-task-input': importstr '../../../lib/prompts/task-input-file.md' }), annotations={ 'egregon.ai/memory-operation-id': context.operation_id }),
    ] + egregon.grant(name + '-bank',
                      context.bank.namespace,
                      principal,
                      egregon.memoryPermissions(context.bank, ['get', 'submit_result'] + readVerbs + (if selection then [] else ['reflect', 'cancel_reflect']))) + (if selection then std.flattenArrays([
                                                                                                                                                                      // Existing projections of the policy, in their own namespaces: the role follows the protected resource. The right recall_extended is the one the Memory-controller asks for every projection a search reads through.
                                                                                                                                                                      egregon.grant(name + '-projection-' + ns, ns, principal, [
                                                                                                                                                                        egregon.permission(['memoryprojections'], std.set([p.name for p in lines if p.namespace == ns]), ['get', 'use', 'recall_extended']),
                                                                                                                                                                      ])
                                                                                                                                                                      for ns in projectionNamespaces
                                                                                                                                                                    ]) else egregon.grant(name + '-projection', namespace, principal, [
                                                                                                                                                                      egregon.permission(['memoryprojections'], [line.name for line in lines], ['get', 'use']),
                                                                                                                                                                    ])) + egregon.grant(name + '-control', namespace, principal, [
      egregon.permission(['agents'], [name], ['get', 'Complete', 'Wait']),
      egregon.permission(['sandboxes'], [sandbox], ['CreateTask', 'ListTasks', 'TaskOutput', 'TaskStop']),
      egregon.permission(['mcps'], [queue.mcp.name], ['get', 'finish_replies']),
    ] + (if selection then [] else [
           egregon.permission(['agents'], children, ['get', 'message']),
           egregon.permission(['agentsgroups'], [child + '-workers' for child in children], ['subscribe']),
           egregon.permission(['templateruns'], null, ['create']),
           egregon.permission(['templateruns'], children, ['get', 'delete']),
         ])) + egregon.agent(name,
                             namespace,
                             model=std.get(settings, 'model', 'gpt-6.1-sol'),
                             route=settings.route,
                             effort='low',
                             sandbox_name=sandbox,
                             autostart=false,
                             complete_protection={ enabled: true },
                             smart_compaction=if selection then false else null,
                             default_bucket={ kind: 'ClusterBucket', name: 'files' },
                             prompts={ [if selection then '10-task-input']: importstr 'prompts/selector-input.md' },
                             prompts_selectors={ '10-research': egregon.promptSelector(namespace, name) },
                             wave=0,
                             annotations={
                               'egregon.ai/memory-operation-id': context.operation_id,
                               'egregon.ai/show-in-ui': 'true',
                               'egregon.ai/display-name': (if selection then 'MM selector — ' else 'Reflect MM — ') + name,
                             },
                             labels={
                               'app.kubernetes.io/instance': name,
                               'memory.egregon.ai/worker': 'true',
                               'memory.egregon.ai/role': if selection then 'mm-selector' else 'mm-researcher',
                               'queue-input': 'reflect',
                             }),
}
