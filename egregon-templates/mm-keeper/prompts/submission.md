# Submit and finish

Create one candidate file `$EGREGON_RUNTIME_WORKDIR/<operation_id>/submit-<candidate_id>.json`:

```json
{"operation_id":"<current operation ID>","candidate_id":"candidate-1","result":{}}
```

Fill `result` for the operation kind. Create the file and submit it in the same Bash call. Use the deployment's bank address:

```sh
egregon memorybank/<bank.namespace>/<bank.name>/submit_result \
  --target-uid <bank.uid> --args @$EGREGON_RUNTIME_WORKDIR/<operation_id>/submit-<candidate_id>.json
```

No memory binding is required. Read the small response directly; do not add a separate file-read step for a receipt. Inspect one representation of the result. For an unexpectedly large response, use `--result-file` and extract its outcome and errors without truncating them. Consult specific command help only when arguments are unknown or rejected.

- **Accepted:** the operation is closed. Update your working copy with the accepted changes. If completed material is ready for a useful compaction batch, stage it under the context instructions before finishing; no cleanup call is required when there is nothing useful to remove. Then finish with `egregon static/Complete --report '<operation_id, candidate_id, short outcome>'`. Do not submit another result or wait for a staged proposal to be applied before completing the operation.
- **Validation failed:** nothing was applied. Correct the reported errors and use a new candidate ID. For `edit_not_found` or `edit_ambiguous`, read the current MM before recalculating edits.
- **Nothing sent (exit 4), or explicitly no effect:** retry the unchanged candidate when the transient failure clears. Do not redo the reasoning or create a new candidate for a delivery retry.
- **Unknown outcome (exit 7 or `effect: unknown`):** keep the candidate unchanged. Read `get_mental_model_operation` for this operation, or repeat the same `submit_result` with the same file and candidate ID to obtain its recorded outcome. Never change the body under an existing candidate ID.
- **Cancelled, deleted or otherwise permanently refused:** report the exact reason through Complete. Do not claim a successful result. Other CLI errors require correcting the invocation, not assuming acceptance.

Always check command success before continuing. A command after `;`, a truncated receipt or successful Complete does not prove that submission or compaction staging succeeded. Preserve unresolved outcome information. Use the working directory for scratch files, with each operation in its own directory.
