local config = std.parseJson(std.extVar('config'));
local settings = std.get(config.models, 'reflect_researcher', config.models.memory);
local egregon = import '../../../lib/egregon.libsonnet';
// One TemplateRun of this source is one helper of a researcher: launched by the researcher's Agent through the personal Template-controller `invoke` (the Run is owned by that Agent and
// lives in its namespace), it analyses parts of the researcher's material that arrive as messages and reports through Complete.
// It holds no memory, queue or Run rights.
local workspace = std.extVar('workspace');
// The sandbox image is instance-specific: the owner of the instance sets it in the ClusterTemplate (template.jsonnet).
local sandboxImage = std.extVar('sandbox_image');

local alnum = 'abcdefghijklmnopqrstuvwxyz0123456789';
local isLabel(value) =
  std.isString(value) && std.length(value) > 0 && std.length(value) <= 63 &&
  std.member(alnum, value[0]) && std.member(alnum, value[std.length(value) - 1]) &&
  std.all([std.member(alnum + '-', ch) for ch in std.stringChars(value)]);
local nonEmptyString(value) = std.isString(value) && std.length(value) > 0;
local isHex16(value) = std.isString(value) && std.length(value) == 16 && std.all([std.member('0123456789abcdef', ch) for ch in std.stringChars(value)]);
local isSlot(value) = std.isString(value) && std.member([std.toString(k) for k in std.range(1, 16)], value);

function(namespace, parent_name, slot, sandbox='memory-workers')
  assert nonEmptyString(sandboxImage) : 'extVar sandbox_image must be non-empty';
  assert std.startsWith(workspace, 'root:') : 'workspace must be the injected root:<tenant slug> path';
  // The render cannot read the namespace of its Run (the engine's application namespace is an internal encoding): the caller names it,
  // and the Template-controller refuses any output outside the namespace of the Run, so a wrong value fails the Run's sync.
  assert isLabel(namespace) : 'namespace must be a DNS label of 1..63 characters, the namespace of this TemplateRun';
  // The parent is the Agent of a researcher of reflect-researcher, in the same namespace: reflect-<16 hex>.
  assert std.startsWith(parent_name, 'reflect-') && isHex16(std.substr(parent_name, 8, 16)) && std.length(parent_name) == 24 :
         'parent_name must be a reflect-researcher Agent name: reflect-<16 hex digits>';
  assert isSlot(slot) : 'slot must be a decimal number from 1 to 16 without leading zeros';
  local slug = std.substr(workspace, 5, std.length(workspace) - 5);
  assert isLabel(slug) && !std.member(slug, '--') : 'tenant slug must be a DNS label without --';
  assert std.length(slug) + std.length(namespace) <= 51 : 'tenant slug + namespace exceed the execution namespace limit';
  local helper = parent_name + '-h' + slot;
  local groupName = helper + '-workers';
  local sandboxName = sandbox;

  // See services/egregon/core/agentprincipal: an Agent's principal is known before CREATE, by names alone.
  local principal = egregon.principal(workspace, namespace, helper);
  local helperLabels = { 'app.kubernetes.io/instance': helper };
  local deployment = (importstr 'prompts/deployment.md') % [slot, parent_name, namespace, helper];
  [
    // Wave -2: everything the later waves read or are authorized by.
    egregon.promptConfig(helper + '-prompts', namespace, helper, { '00-role': importstr 'prompts/role.md', '10-deployment': deployment }),
    egregon.agentsGroup(
      groupName,
      namespace,
      selectors={ helper: { matchLabels: helperLabels } },
      wave=-2,
    ),
  ] + egregon.grant(helper + '-control', namespace, principal, [
    { apiGroups: ['egregon.ai'], resources: ['agents'], resourceNames: [helper], verbs: ['Complete', 'Wait'] },
    { apiGroups: ['egregon.ai'], resources: ['sandboxes'], resourceNames: [sandboxName], verbs: ['CreateTask', 'ListTasks', 'TaskOutput', 'TaskStop'] },
  ], wave=-2) + [
    // Wave -1: Ready while the helper does not exist yet; the Template-controller waits for Ready=True of this generation.
    // The researcher holds subscribe on this group (its own Role), the subscription addresses the parent by name.
    egregon.lifecycleSubscription(
      helper + '-lifecycle',
      namespace,
      subscriber={ kind: 'Agent', name: parent_name },
      agents_group={ kind: 'AgentsGroup', namespace: namespace, name: groupName },
      events=egregon.lifecycleEvents,
      wave=-1,
    ),
  ] + egregon.agent(
    helper,
    namespace,
    model=std.get(settings, 'model', 'claude-opus-5-5'),
    // The Route that serves the model; the Workspace owner creates it, the template never does.
    route=settings.route,
    effort='low',
    default_bucket={ kind: 'ClusterBucket', name: 'files' },
    autostart=true,
    complete_protection={ enabled: true },
    prompts_selectors={
      '10-helper': egregon.promptSelector(namespace, helper),
    },
    sandbox_name=sandboxName,
    wave=0,
    // The worker label joins the AgentsGroup memory-workers, whose binding carries the Workspace entry right.
    // The group of this helper selects only its instance label, never the worker label.
    labels=helperLabels { 'memory.egregon.ai/worker': 'true' },
  )
