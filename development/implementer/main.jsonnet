local config = std.parseJson(std.extVar('config'));
local egregon = import '../../lib/egregon.libsonnet';
local team = import '../context.libsonnet';
local memory = import '../memory/task.libsonnet';

function(name, task_id, assignment, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name)
  local group = name + '-completion';
  local dispatcherID = memory.dispatcherID(dispatcher_namespace, dispatcher_name);
  local context = team.context(task_id, dispatcher_namespace, dispatcher_name, creator_namespace, creator_name) + {
    memory: memory.context(team.namespace, task_id, dispatcherID),
  };
  [
    egregon.agentsGroup(group,
                        team.namespace,
                        selectors={ worker: { matchLabels: team.labels(task_id, 'implementer') + { 'app.kubernetes.io/instance': name } } },
                        wave=-2),
  ] + egregon.grant(group,
                    team.namespace,
                    egregon.principal(std.extVar('workspace'), creator_namespace, creator_name),
                    [egregon.permission(['agentsgroups'], [group], ['subscribe'])],
                    wave=-2) + [
    egregon.lifecycleSubscription(team.namespace + '.' + group,
                                  creator_namespace,
                                  subscriber={ name: creator_name },
                                  agents_group={ namespace: team.namespace, name: group },
                                  events=['completed'],
                                  wave=-1),
  ] + egregon.agent(name,
                    config.namespace,
                    model=std.get(config.models.implementer, 'model', 'claude-sonnet-5-5'),
                    route=config.models.implementer.route,
                    effort=std.extVar('implementer_effort'),
                    sandbox_name=task_id + '-sandbox',
                    smart_compaction=true,
                    default_bucket={ kind: 'ClusterBucket', name: 'files' },
                    autostart=true,
                    complete_protection={ enabled: true },
                    memory_selectors=null,
                    retain=null,
                    prompts={
                      '10-common.00-platform': (importstr '../prompts/common.md') % { namespace: config.namespace },
                      '10-common.10-dsl': (importstr '../chat/prompts/dsl.md') % { project: config.project },
                      '10-common.20-context': importstr '../prompts/context.md',
                      '40-development.00-cli': importstr '../prompts/platform/cli.md',
                      '40-development.10-github': importstr '../prompts/platform/github.md',
                      '40-development.20-project': std.manifestJson({ repository: config.repository, base_branch: config.base_branch, github: config.github }) + '\n' + config.project_instructions,
                      '80-deployment': 'The creator of this Run and author of its initial assignment is `' + context.creator.namespace + '/' + context.creator.name + '` (CLI: `--namespace ' + context.creator.namespace + ' --name ' + context.creator.name + '`). This identifies the launch and assignment author; follow the escalation path defined by your role.\nYour concrete Egregon deployment context follows. These are resource addresses and task settings.\n' + std.manifestJson(context { 'self': { namespace: config.namespace, name: name }, role: 'implementer', workspace: std.extVar('workspace') }),
                      '90-assignment': 'Initial assignment supplied by your creator:\n\n' + assignment,
                    } + { '30-role.10-lifecycle': importstr '../prompts/protected-worker.md', '20-coder.00-coding': importstr '../prompts/coder.md', '30-role.00-role': importstr '../prompts/implementer.md' },
                    wave=1,
                    labels={ 'development.egregon.ai/role': 'implementer', 'app.kubernetes.io/instance': name, 'development.egregon.ai/task': task_id, ctx: task_id, dispatcher: dispatcherID },
                    annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'implementer' + ' — ' + name })
