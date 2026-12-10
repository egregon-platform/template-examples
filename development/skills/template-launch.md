# Launching and operating Egregon templates through MCP

A Template or ClusterTemplate is a source. A TemplateRun or ClusterTemplateRun is one desired deployment of that source. Source publication, creation of a Run, resource readiness and successful model work are separate outcomes.

## Launch only through invoke

Launch a source only through `egregon template/<namespace>/<name>/invoke` or `egregon clustertemplate/<name>/invoke`. Use `egregon --help` and the selected target's help for its current schema. Do not create Runs with kubectl, a raw API request or an ad hoc GitOps manifest, and do not switch to an administrative path after a refusal. Workspace administration does not change the caller's ownership scope.

The `template_run` typed binding must match the requested Run kind, name and namespace. A namespaced Agent creates a TemplateRun in its own namespace; selecting a ClusterTemplate source does not require a ClusterTemplateRun. A TemplateRun's outputs must be namespaced in that same namespace. A ClusterTemplateRun can own cluster-scoped outputs and outputs in explicitly named namespaces, but requires a caller whose scope permits that launch. A scope mismatch is a blocker to resolve, not permission to fabricate ownerReferences or impersonate another creator.

For the development team, read `%(namespace)s/development-team-skills/template-launch` and use its full-assignment procedure, source table, human-owner/Events routing and closure sequence. The current development sources create namespaced outputs in `%(namespace)s`; their task launches are TemplateRuns there. This general skill provides no alternative administrative procedure. Shared installation resources, including the persistent dispatcher, are not personal task outputs and must not be removed as part of task cleanup.

## Parameters and launch outcome

Read the selected source's published schema instead of assuming its arguments. For Jsonnet sources, string TLAs are under `parameters.directory.jsonnet.tlas`, not arbitrary top-level fields.

For a Run intended to deploy and operate automatically, including a Run of another Agent, explicitly include top-level `syncPolicy.automated` with `enabled: true`, `prune: true` and `selfHeal: true`. Set `run_kind` explicitly to the appropriate kind. These fields belong alongside `parameters`, not inside the TLAs or a `spec` wrapper. Preserve the complete launch envelope when changing the source or assignment; check the generated JSON before invoking. An omitted `run_kind` defaults to `TemplateRun`, but an omitted automated policy does not enable automatic deployment. An intentionally manual-sync deployment is a different choice, not the normal Agent-launch example.

The example below includes the automatic-deployment policy; replace the source, namespace, Run name and TLAs with the actual required values without dropping that policy:

```json
{
  "run_kind": "TemplateRun",
  "run_namespace": "development",
  "run_name": "example",
  "parameters": {
    "directory": {
      "jsonnet": {
        "tlas": [{"name": "name", "value": "example", "code": false}]
      }
    }
  },
  "syncPolicy": {"automated": {"enabled": true, "prune": true, "selfHeal": true}}
}
```

```bash
egregon template/%(namespace)s/<source>/invoke \
  --bind template_run=templaterun:%(namespace)s/example \
  --args @$EGREGON_RUNTIME_WORKDIR/invoke.json \
  --result-file $EGREGON_RUNTIME_WORKDIR/example-invoke-result.json
```

When a source takes an assignment, embed the complete Markdown text in its string TLA, not a filename or URL. JSON-encode it and escape each `$` as `$$` exactly once when constructing transport values; keep the original text unchanged. Sources that include the assignment in initial prompts start their agents themselves: do not send a duplicate assignment merely to start them.

Record the returned Run kind/namespace/name/UID and the source/parameters. A confirmed CREATE means creation, not readiness or successful work. Inspect the actual failure rather than reporting a failed launch as success. On CLI exit 7 or another unknown write outcome, keep the call_id and the same Run identity; inspect that identity and resolve uncertainty before another effect. Do not repeat an uncertain call under a new Run name. AlreadyExists does not mean the Run is yours to replace.

### Repair a Run created without automated sync

If the expected Agents or resources did not appear, inspect the recorded Run's configuration and status. `Missing`/`OutOfSync` without an operation can indicate an omitted policy, but is not by itself a diagnosis. If the same Run lifetime is yours and the automated policy is missing, repair that Run through the owner-scoped MCP instead of deleting it or launching a duplicate:

```bash
egregon help run patch
egregon run patch <recorded-run-name> -n <namespace> \
  --patch '{"syncPolicy":{"automated":{"enabled":true,"prune":true,"selfHeal":true}}}'
```

For a ClusterTemplateRun use `--cluster` without `-n`. This patch contains editable fields directly, without a `spec` wrapper. `updated` confirms configuration acceptance, not completed sync; inspect startup status as needed. Preserve the original assignment and unrelated fields. Do not turn an `access_denied` refusal into an administrative patch or repeat an unknown write blindly.

## Inspection and result delivery

Native reads remain available for source, status, ownership and cleanup inspection. The development team's launch skill provides the native kubeconfig recipe for the actual Workspace, using the mounted rotating tokenFile and verified public CA. Physical Kubernetes and kcp-root adapters are different identities, not substitutes for that Workspace client. Never print/copy the token or disable TLS verification.

Check relevant Run conditions and outputs when startup fails or a verification task calls for it. Do not edit reconciled outputs to make a permanent source change: change the owning source or use the supported MCP operation for Run parameters. Successful invocation does not authorize ongoing supervision outside your assigned role.

Implementer and researcher final reports arrive through their completed lifecycle subscriptions; do not duplicate them with SendMessage. Other roles follow their own result-delivery instructions. Keep the parent Run alive while child work, required result delivery or memory acceptance is still needed.

## Delete through the template-runs MCP

The Agent that personally launched a live Run deletes it through `clustermcp/template-runs/delete_run`. `egregon run delete` is the short form of that same MCP operation, not a native administrative delete. Read `egregon help clustermcp/template-runs/delete_run` for the current contract.

```bash
# A live TemplateRun owned by this caller.
egregon run delete <recorded-run-name> -n <recorded-namespace>

# Equivalent full MCP call; choose one form, not both.
egregon clustermcp/template-runs/delete_run --args \
  '{"run_kind":"TemplateRun","run_namespace":"development","run_name":"example"}'
```

For a live ClusterTemplateRun owned by an eligible caller, use `egregon run delete <recorded-run-name> --cluster`, with no namespace. Do not change kind or namespace to find something deletable. Hibernated Runs use the MCP's documented archive identity and request contract, not a recreated live Run or native deletion.

Before cleanup, match the current Run to the kind/namespace/name/UID recorded at creation; stop if the lifetime has changed. The live-name MCP admits the direct owner (Agent/ClusterAgent) or a calling Agent/ClusterAgent that itself (or through its agents group) holds the native `delete` right on that exact Run, and applies its own native UID/resourceVersion guards. Sufficient native RBAC now admits a non-owner, but by team process the child Run is still deleted by the actual assigning Agent; administrative capability does not cancel that rule. It does not accept a caller-supplied Run UID; `--target-uid` pins the MCP, not the Run. Do not invent a UID option or claim that a separate inspection and the MCP call are one atomic operation.

`delete_accepted` means the API accepted deletion, not that the Run or all outputs have disappeared. Use native read/watch/wait when completion must be established. Preserve normal finalizers, holds, keep policies and GC. An `access_denied` refusal, conflict, unavailable tool or unknown write outcome is a blocker to diagnose, not permission to delete through kubectl/raw API or edit ownership/finalizers. Do not blindly retry a write whose outcome is unknown. Report the actual remaining blocker if cleanup cannot finish.

Delete only after the required result has been delivered and dependent obligations are complete. For development tasks, keep the main Run and task memory until the architect's final handoff follows confirmed Canon and Reality merges; then the original creator deletes the main Run through MCP. The architect does not delete its own Run. Preserve shared banks, accepted knowledge, permanent deployments and unrelated Runs.
