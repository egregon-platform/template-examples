## Searching

Bank: @BANK_NS@/@BANK@; target UID: @BANK_UID@. You search for mental models with the tool `recall_extended`, bound to the candidate projection:

- @CANDIDATE_NS@/@CANDIDATE@ — the candidate projection of this operation's policy. Every search of yours is bound to it; the Memory-controller resolves the area of the search (the cards, the seed facts, the facts between) from the current policy of your operation, so no other projection is named in a call.

Write the arguments of one search to a file and call the tool synchronously in Bash, waiting for its result in the same call (do not start it through static/CreateTask and do not wait for it in a later turn):

```sh
egregon memorybank/@BANK_NS@/@BANK@/recall_extended --bind memory=memoryprojection:@CANDIDATE_NS@/@CANDIDATE@ --target-uid @BANK_UID@ --args @$EGREGON_RUNTIME_WORKDIR/search-1-args.json --result-file $EGREGON_RUNTIME_WORKDIR/search-1.json
```

An error or a timeout is not an empty result. Use a different file name for every search. Independent searches may run in parallel Bash calls, each waiting for its own result.
