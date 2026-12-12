local config = std.parseJson(std.extVar('config'));
local settings = std.get(config.models, 'reflect', config.models.memory);
local egregon = import '../../../lib/egregon.libsonnet';
// Reuse the shipped researcher's four simultaneous child slots. Budgets are instructions, not a runtime quota.
local slots = std.range(1, 4);
local childName(parent, slot) = 'low-h-' + std.substr(std.sha256(parent + '/' + slot), 0, 16);
local fill(text, values) = std.foldl(function(t, key) std.strReplace(t, '@' + key + '@', values[key]), std.objectFields(values), text);
{
  childName: childName,
  researcher(name, namespace, context, call_budget, parent=null, queue=null, assignment=null, sandbox_name='memory-workers', variant={})::
    local principal = egregon.principal(std.extVar('workspace'), namespace, name);
    // Helpers of work admitted before multi-line scopes carry the single `projection` in their research context.
    local lines = if std.objectHas(context, 'projections') then context.projections else [context.projection];
    local readVerbs = ['recall', 'read_mental_model', 'evidence_expand', 'list_memories', 'list_mental_models', 'memory_processing_status'];
    local children = [childName(name, std.toString(k)) for k in slots];
    local sandbox = sandbox_name;
    local cliValues = {
      NAMESPACE: namespace,
      SANDBOX: sandbox,
      BANK_NS: context.bank.namespace,
      BANK: context.bank.name,
      BANK_UID: context.bank.uid,
      PROJECTIONS: std.join('\n', [
        '- ' + line.namespace + '/' + line.name + (if std.objectHas(line, 'key') then ' — line `' + line.key + '`, purpose `' + std.get(line, 'purpose', '') + '`' else '')
        for line in lines
      ]),
      PROJECTION_NS: lines[0].namespace,
      PROJECTION: lines[0].name,
      READ_VERBS: importstr 'prompts/read-verbs.md',
      AGENT: name,
      CONTEXT: std.manifestJson(context),
      SLOT_TABLE: std.join('\n', ['slot ' + k + ': ' + childName(name, std.toString(k)) for k in slots]),
    };
    local cli = fill(importstr 'prompts/cli.md', cliValues {
      HELPERS: fill(std.get(variant, 'helpers', (importstr 'prompts/helpers.md') % { namespace: config.namespace }), cliValues),
    });
    [
      egregon.promptConfig(name + '-prompts', namespace, name, {
        '00-research': std.get(variant, 'research', importstr 'prompts/research.md'),
        '10-role': if parent == null then std.get(variant, 'root', importstr 'prompts/root.md') else std.get(variant, 'helper', importstr 'prompts/helper.md'),
        [if parent != null && std.get(context, 'knowledge_kind', 'general') != 'general' then '12-mm-knowledge']: (import '../../../lib/mm-semantics.libsonnet')[context.knowledge_kind],
        '20-cli': cli,
        '30-assignment-context': 'Deployment data:\n' + std.manifestJson({
          call_budget: std.parseInt(call_budget),
          parent: if parent == null then null else { namespace: namespace, name: parent },
          research_context: context,
        }),
        [if assignment != null then '40-assignment']: '# Initial research assignment\n\n' + assignment,
      } + std.get(variant, 'extra_prompts', {}), annotations={ 'egregon.ai/memory-operation-id': context.operation_id }),
      egregon.agentsGroup(name + '-workers',
                          namespace,
                          selectors={ member: { matchLabels: { 'app.kubernetes.io/instance': name } } },
                          wave=-2),
    ] + egregon.grant(name + '-bank',
                      context.bank.namespace,
                      principal,
                      egregon.memoryPermissions(context.bank, ['get'] + readVerbs + if parent == null then ['submit_result'] else [])) + egregon.grant(name + '-projection', lines[0].namespace, principal, [
      egregon.permission(['memoryprojections'], [line.name for line in lines], ['get', 'use']),
    ]) + egregon.grant(name + '-control', namespace, principal, [
      egregon.permission(['agents'], [name], ['get', 'Complete', 'Wait'] +
                                             (if std.get(variant, 'smart_compaction', false) == true then ['read_transcript'] + egregon.smartCompactionVerbs else [])),
      egregon.permission(['sandboxes'], [sandbox], ['CreateTask', 'ListTasks', 'TaskOutput', 'TaskStop']),
      egregon.permission(['agents'], children + (if parent == null then [] else [parent]), ['get', 'message']),
      egregon.permission(['agentsgroups'], [n + '-workers' for n in children], ['subscribe']),
      // get on the shared helper ClusterTemplate comes from the namespace's reflect-researchers group.
      egregon.permission(['templateruns'], null, ['create']),
      egregon.permission(['templateruns'], children, ['get', 'delete']),
    ] + if queue == null then [] else [
      egregon.permission(['mcps'], [queue.mcp.name], ['get', 'finish_replies']),
    ]) + (if parent == null then [] else [
            egregon.lifecycleSubscription(name + '-lifecycle',
                                          namespace,
                                          subscriber={ kind: 'Agent', name: parent },
                                          agents_group={ kind: 'AgentsGroup', namespace: namespace, name: name + '-workers' },
                                          events=egregon.lifecycleEvents,
                                          wave=-1),
          ]) + egregon.agent(
      name,
      namespace,
      model=std.get(variant, 'model', std.get(settings, 'model', 'gpt-6.1-sol')),
      route=std.get(variant, 'route', settings.route),
      effort=std.get(variant, 'effort', if parent == null then 'high' else 'medium'),
      sandbox_name=sandbox,
      smart_compaction=std.get(variant, 'smart_compaction', null),
      autostart=parent != null,
      complete_protection={ enabled: true },
      default_bucket={ kind: 'ClusterBucket', name: 'files' },
      prompts_selectors={ '10-research': egregon.promptSelector(namespace, name) },
      wave=0,
      annotations={
        'egregon.ai/memory-operation-id': context.operation_id,
        'egregon.ai/show-in-ui': 'true',
        'egregon.ai/display-name': std.get(variant, 'display_name', (if parent == null then 'Reflect low — ' else 'Reflect low helper — ') + name),
      },
      labels={
        'app.kubernetes.io/instance': name,
        'memory.egregon.ai/worker': 'true',
        'memory.egregon.ai/role': if parent == null then 'low-researcher' else 'low-helper',
        [if parent == null then 'queue-input']: 'reflect',
      } + std.get(variant, 'labels', {}),
    ),
}
