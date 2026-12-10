local actor = import '../actor.libsonnet';

// Every helper can invoke this same source for a narrower research question.
// The root Run owns the reading projection; children only receive get/use on it.
function(namespace, parent_name, slot, research_context, call_budget, assignment, sandbox='memory-workers')
  actor.researcher(
    actor.childName(parent_name, slot),
    namespace,
    std.parseJson(research_context),
    call_budget,
    parent=parent_name,
    assignment=assignment,
    sandbox_name=sandbox,
  )
