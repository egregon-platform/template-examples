# A small scripted workflow

```text
External application → ExternalClient → Queue
    → intake → budget check ───────┐
             → requirements check ┴→ writer → Queue result
```

Read `main.jsonnet` for the Queue, ExternalClient, source Template and permissions; then `worker/main.jsonnet` for the four explicit Agent declarations and their script mounts. Role texts are in `prompts/`; `steps.py` owns the state machine and `native.py` is its native API client.

Use this folder's `config.example.jsonnet`. Install with `example=workflow` in a fresh namespace. Set `models.workflow.route` (the default model is `gpt-6.1-sol`), the Sandbox image and public native API coordinates. This example needs neither a GitHub adapter nor project memory.

The Queue creates a fresh worker TemplateRun for each request, up to two simultaneously. Each worker has four agents, a shared Sandbox and a mounted script ConfigMap. The intake script creates a **separate mutable state ConfigMap** owned by its intake Agent, so native GC follows the worker lifecycle and GitOps cannot reset state to the initial value. Read-only ConfigMap mounts contain code/configuration, not a writable state file.

## Connect the external client

After `ExternalClient workflow-client` and `Queue requests` are ready, run as the installation operator:

```sh
python3 workflow/connect-client.py --namespace <namespace>
```

The script reads their actual live identities and grants this ExternalClient access to this Queue and its child MCP. It reads no credential. Re-run after recreating either resource, because the identities changed. The namespaced Role/Binding belong to the ExternalClient lifetime. A separate binding grants native Workspace entry through the setup’s entry ClusterRole; it follows the installation namespace lifetime.

An external application receives the client's key through the operator's trusted secret-delivery process. The key is not a template parameter and is not stored in this repository. Read the API URL from `ExternalClient.status.endpoints.api` and the Queue MCP from `Queue.status.mcp`; do not construct either from a guessed UID.

The HTTP `POST <api>/calls` body selects that MCP's `enqueue` function:

```json
{
  "ref": {"kind":"Mcp","namespace":"<namespace>","name":"<queue status.mcp.name>","tool":"enqueue"},
  "arguments": {
    "payload": {
      "title":"Laptop for the support desk",
      "description":"Replace the broken support-desk laptop used for customer calls.",
      "amount":1200,
      "budget_limit":1500
    },
    "expected_replies":1,
    "response_schema": {
      "type":"object","additionalProperties":false,
      "required":["approved","summary"],
      "properties":{"approved":{"type":"boolean"},"summary":{"type":"string","minLength":1}}
    }
  }
}
```

Use `Authorization: Bearer <the client's key>` and an `Idempotency-Key` for the logical external call. Parse the actual enqueue outcome and retain its `task_id`; accepted enqueue does not mean workflow completion. Use the Queue's `subscribe`/`get_task` tools through the same ExternalClient interface to observe the task and final result; asynchronous results are delivered through its inbox/lease/ACK protocol. A new CLI/API logical request is not a retry of the previous one merely because it has the same payload.

The business result is in the subscription's **PROGRESS** message; **FINAL** is a closure marker with a count, not the request decision. Handle the result before acknowledging its ExternalClient inbox lease. Retain the opaque result cursor after processing; if a delivery is missed, subscribe again with `after` set to that cursor (omit it when no result was processed). Do not treat a FINAL count larger than the results you actually processed as success: resume the stored stream or report the gap. Replaying a subscription does not enqueue another business task.


## State and validation

`steps.py` owns the transitions. Agents supply JSON results; the script verifies the current caller's native identity, exact result fields/types, task identity and current phase. Budget approval must agree with the numeric comparison, and final approval must agree with both reviews. Invalid results do not update state or send next-step messages.

An identical repeated result returns `already_accepted` without sending again. A different result for a completed step or an out-of-order step is refused. ConfigMap `resourceVersion` protects simultaneous review updates; after both are accepted, only the transition that completes the pair schedules the writer.

This remains an **example**, not a new workflow engine: state update and message delivery are separate operations. A failed/unknown send is visible and requires operator diagnosis; there is no automatic crash recovery, outbox or exactly-once promise. Do not retry by changing task/step identity to bypass a refusal. Final results live in the Queue, not only in a worker's soon-to-be-deleted ConfigMap.

Try both an approved request and a request over budget. During a test step, submit an invalid result and then the corrected result; submit the identical accepted result again and check that it does not advance twice. After all tasks close, delete the setup through the Run MCP and confirm that its worker Runs and runtime state were collected.
