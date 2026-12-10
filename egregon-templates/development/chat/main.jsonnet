local project = import '../../project.libsonnet';
local egregon = import '../../libs/egregon.libsonnet';
local workspace = std.extVar('workspace');
local alnum = 'abcdefghijklmnopqrstuvwxyz0123456789';
local isLabel(value) =
  std.isString(value) && std.length(value) > 0 && std.length(value) <= 63 &&
  std.member(alnum, value[0]) && std.member(alnum, value[std.length(value) - 1]) &&
  std.all([std.member(alnum + '-', ch) for ch in std.stringChars(value)]);

function(name='chat', namespace=project.namespace, sandbox='chats')
  assert isLabel(name) : 'name must be a DNS label of 1..63 characters';
  assert isLabel(namespace) : 'namespace must be a DNS label of 1..63 characters';
  assert std.startsWith(workspace, 'root:') : 'workspace must be the injected root:<tenant slug> path';
  local slug = std.substr(workspace, 5, std.length(workspace) - 5);
  assert isLabel(slug) && !std.member(slug, '--') : 'tenant slug must be a DNS label without --';
  assert std.length(slug) + std.length(namespace) <= 51 : 'tenant slug + namespace exceed the execution namespace limit';
  // init grants Workspace admin to the development-chats native Group once.
  // A chat Run owns its namespaced Agent and prompts; namespace init owns the shared Sandbox.
  egregon.agent(
      name, namespace,
      model=project.models.chat.model,
      route=project.models.chat.route,
      effort=project.models.chat.effort,
      smart_compaction=true,
      autostart=false,
      complete_protection={ enabled: false },
      default_bucket={ kind: 'ClusterBucket', name: 'files' },
      automatic_memory_enabled=false,
      prompts={
        '00-main': importstr 'prompts/main.md',
        '01-dsl': importstr 'prompts/dsl.md',
        '02-chunk-context': importstr '../team/prompts/chunk-context.md',
        '03-reasoning-memory': importstr '../team/prompts/reasoning-memory.md',
        '04-context': importstr '../team/prompts/context.md',
        '05-topic-mental-models': (importstr 'prompts/topic-mental-models.md') % { namespace: namespace },
        '10-egregon': (importstr 'prompts/egregon.md') % { namespace: namespace },
      },
      prompts_selectors={
        '20-development': egregon.promptSelector(project.namespace, 'development-shared'),
      },
      sandbox_name=sandbox,
      retain={ banks: ['default'] },
      wave=1,
      labels={ chat: 'true', 'app.kubernetes.io/instance': name, 'development.egregon.ai/role': 'chat' },
      annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Chat — ' + name },
  )
