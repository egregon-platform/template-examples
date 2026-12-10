**Run recall synchronously by calling the CLI directly in Bash, and wait for its result in the same call.** Do not start recall through static/CreateTask, use static/Wait or TaskOutput to wait for recall, or defer receiving the result to another turn. Write the recall arguments to $EGREGON_RUNTIME_WORKDIR/recall-1-args.json and call:

```sh
egregon memorybank/@BANK_NS@/@BANK@/recall --bind memory=memoryprojection:@PROJECTION_NS@/PROJECTION --target-uid @BANK_UID@ --args @$EGREGON_RUNTIME_WORKDIR/recall-1-args.json --result-file $EGREGON_RUNTIME_WORKDIR/recall-1.json
```

After the command finishes, read the result from the file and check the call's outcome. An error or timeout is not an empty search result. Use different filenames for different searches. Independent searches may run in parallel Bash calls, each of which waits for its own recall. Do not add shell sleep, polling loops or repeated launches of the same search as a way to wait.

Replace PROJECTION in the command with the projection name for the required line. Other reads use the same --bind memory and --target-uid; save their large responses through --result-file as well.

