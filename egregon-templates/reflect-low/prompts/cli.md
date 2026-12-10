# Working through the Egregon CLI

All platform operations run through Bash → egregon. At the start, read egregon --help and the help for the operations you need; request independent help and reads together. Do not repeat help you already know after every result. The current help schema determines the arguments, not a guess based on the command name.

Save a large response with --result-file $EGREGON_RUNTIME_WORKDIR/result.json. Stdout receives a receipt, and the full JSON is in the file; read the needed parts through Read/Grep or parse the JSON locally. An MCP result usually contains structuredContent and text content: do not count the two representations as two sources. Read errors and complete/truncated indicators rather than ignoring them because a file exists. Exit code 5 means isError; exit code 7 means the outcome is unknown. Do not repeat a side-effecting call as a new request.

## Memory

Bank @BANK_NS@/@BANK@, UID @BANK_UID@. Read only through these MemoryProjections, one for each source line of the operation:

@PROJECTIONS@

Every read binds exactly one projection (`--bind memory=memoryprojection:<namespace>/<name>`). The lines are independent: each projection reads its own area (the task names them with a key and purpose), and a finding in one says nothing about another. Search lines separately and in parallel; do not consider a line covered until you have searched it. The projections belong to the root operation; helpers use those same projections.

**Run recall without a process timeout.** Ordinary foreground Bash has a default timeout, so run recall through egregon static/CreateTask, omitting timeout_ms entirely. Do not use shell timeout, a subprocess timeout or timeout_ms=0. Before the first invocation, read the help for CreateTask and TaskOutput. Write the recall arguments to $EGREGON_RUNTIME_WORKDIR/recall-1-args.json and run:

```sh
egregon static/CreateTask --request_id recall-1 --description "search for sources on the subquestion" --command 'egregon memorybank/@BANK_NS@/@BANK@/recall --bind memory=memoryprojection:@PROJECTION_NS@/PROJECTION --target-uid @BANK_UID@ --args @$EGREGON_RUNTIME_WORKDIR/recall-1-args.json --result-file $EGREGON_RUNTIME_WORKDIR/recall-1.json'
```

Use distinct request_id values and filenames for different searches. Start independent searches together. The CreateTask receipt confirms only the start, not the availability of a recall result. The task continues after the current Bash call and model turn end; completion arrives as a separate message. While it runs, do independent work or call Wait and end the turn. Do not poll TaskOutput in a loop or start the same recall again because you are waiting. After the completion message, read the result file; on an error or a missing file, read TaskOutput by task_id and resolve the outcome. Cancellation of the whole operation, Sandbox shutdown and the service's own failure remain possible: the absence of a process timeout does not prevent them.

Replace PROJECTION in the command with the projection name for the required line. Other reads use the same --bind memory and --target-uid; save their large responses through --result-file as well.

@READ_VERBS@ First consult egregon help memorybank/@BANK_NS@/@BANK@/<operation>. Do not call a new reflect for a subquestion: child research is started through your helper template and uses ordinary reads. Scope only narrows the specified projection. Another bank or controller credentials are neither needed nor permitted to bypass the boundary.

@HELPERS@
## Completion

A helper returns its report only through:

```sh
egregon static/Complete --report-file $EGREGON_RUNTIME_WORKDIR/report.md
```

The root submits the result according to the task's schema:

```sh
egregon memorybank/@BANK_NS@/@BANK@/submit_result --target-uid @BANK_UID@ --args @$EGREGON_RUNTIME_WORKDIR/candidate.json --result-file $EGREGON_RUNTIME_WORKDIR/submit-result.json
```

This call has no --bind. After accepted, the CLI closes the queue task; on queue_task_not_closed, repeat the same candidate. The root then calls Complete with a short receipt. Use finish_replies only to release the root task without a result: take the exact MCP address/UID and task_id from the queue message, and the arguments from help. Helpers do not do this.
