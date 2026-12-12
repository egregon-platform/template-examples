local config = std.parseJson(std.extVar('config'));
local egregon = import '../../lib/egregon.libsonnet';
local workspace = std.extVar('workspace');
function(name='chat', namespace=config.namespace, sandbox='chats')
  // init grants Workspace admin to the development-chats native Group once.
  // A chat Run owns its namespaced Agent and prompts; namespace init owns the shared Sandbox.
  egregon.agent(
    name,
    namespace,
    model=std.get(config.models.chat, 'model', 'gpt-6.3-astra'),
    route=config.models.chat.route,
    effort=config.models.chat.effort,
    smart_compaction=true,
    autostart=false,
    complete_protection={ enabled: false },
    default_bucket={ kind: 'ClusterBucket', name: 'files' },
    automatic_memory_enabled=false,
    prompts={
      '00-main': (importstr 'prompts/main.md') % { namespace: config.namespace },
      '01-dsl': (importstr 'prompts/dsl.md') % { project: config.project },
      '02-chunk-context': importstr '../prompts/chunk-context.md',
      '03-reasoning-memory': (importstr '../prompts/reasoning-memory.md') % { namespace: config.namespace, project: config.project },
      '04-context': importstr '../prompts/context.md',
      '05-topic-mental-models': (importstr 'prompts/topic-mental-models.md') % { namespace: config.namespace },
      '10-egregon': (importstr 'prompts/egregon.md') % { namespace: config.namespace },
    },
    prompts_selectors={
      '20-development': egregon.promptSelector(config.namespace, 'development-shared'),
    },
    sandbox_name=sandbox,
    retain={ banks: ['default'] },
    wave=1,
    labels={ chat: 'true', 'app.kubernetes.io/instance': name, 'development.egregon.ai/role': 'chat' },
    annotations={ 'egregon.ai/show-in-ui': 'true', 'egregon.ai/display-name': 'Chat — ' + name },
  )
