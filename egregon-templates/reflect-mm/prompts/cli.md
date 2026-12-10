# Egregon CLI

Run platform operations through Bash → egregon. Use the command forms supplied here. Read help for a specific operation only when a required argument or response contract is unknown or the CLI reports a schema mismatch; do not start with general egregon --help or repeat known help.

For large responses use --result-file and extract the needed fields in the same Bash call, after checking the command succeeded. MCP results contain structuredContent and a text content representation of the same result: consume one representation only. Preserve errors and pagination/completeness information. Exit 5 means isError; exit 7 means outcome unknown and must not be retried as a new request.

@READING@

## Submission

Write the candidate and submit it in the same Bash call. The small submission response goes directly to stdout; do not save it to a result file and spend another model call reading the receipt.

```sh
egregon memorybank/@BANK_NS@/@BANK@/submit_result --target-uid @BANK_UID@ --args @$EGREGON_RUNTIME_WORKDIR/candidate.json
```

This call has no --bind. Inspect acceptance and queue closure, then call:

```sh
egregon static/Complete --report 'Selection or document accepted; queue task closed.'
```
