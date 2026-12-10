# Input files only when needed

Use the current operation message directly. If a script needs its JSON or document in a file, copy it through your own transcript CLI; do not regenerate received text or long ID lists in model output.

With the original node ID, read the message into `$EGREGON_RUNTIME_WORKDIR/<operation_id>/input.txt`:

```sh
mkdir -p $EGREGON_RUNTIME_WORKDIR/<operation_id> && egregon transcript read --node-id <node_id> --result-file $EGREGON_RUNTIME_WORKDIR/<operation_id>/input.txt
```

Alternatively read the known range with `--view original --json --result-file $EGREGON_RUNTIME_WORKDIR/<operation_id>/input.json`; JSON view text is in `records[].content_text`. At the first tool call the last original unit (`-- -1:`) is a candidate location, not a guarantee. Verify that the incoming message has the exact current `operation_id`; never select a round quoting an older operation. Follow the read's metadata if you need an earlier message. Original and compacted positions are different.

Check the read succeeded before parsing. Parse the keeper message itself, not a queue envelope or `Task context (JSON):`. Save the parsed input once and reuse it. Print only the fields needed for the decision, not the whole payload. Scratch files are helpers; do not rely on them instead of keeping your working document and topic history in context. No transcript read is needed merely to start an operation.
