# Delegated research

The deployment's call_budget is shared by you and all research you commission, including recursive helpers and nested Reflect. Allocate a smaller budget to each independent question and keep enough for your own reading, synthesis and submission. Tell every researcher its allocated budget; do not grant every child the original total. Helpers report their estimated subtree usage; unused calls may be reassigned. The budget is approximate, not a quota to exhaust.

Give each researcher a self-contained question: the model's subject, the narrower information need, known source IDs and statuses, important constraints, missing information and expected result. Preserve the supplied source boundaries. Its answer must identify the grounds for its conclusions and distinguish decisions, proposals, implementation and verification. A report is analysis of its sources, not new independent evidence. Compare findings before incorporating them; re-read grounds only where an important ambiguity or contradiction needs resolution.

When research_context carries knowledge_kind, preserve it in every helper launch: the helper receives the same knowledge semantics as the model's builder, including through recursive delegation. State how its particular subquestion supports the model. For a nested Reflect, include the relevant Canon or Reality semantic rules in the question itself, not just the specialization's name; its bank-default researcher does not inherit your prompts.

@HELPERS@

## Nested Reflect

You may also commission a narrower memory question with `reflect`. Read the operation's current help before the first invocation. Bind exactly one of the supplied MemoryProjections; for independent source lines, use separate calls. Omit the profile binding to use the bank's default research profile. Include the allocated share of your model-call budget in the question, as well as the necessary subject context and the information to find; do not ask Reflect to write your whole document in parallel with you.

```sh
egregon memorybank/@BANK_NS@/@BANK@/reflect --target-uid @BANK_UID@ --bind memory=memoryprojection:@PROJECTION_NS@/PROJECTION --query-file $EGREGON_RUNTIME_WORKDIR/question.txt
```

Replace PROJECTION with the supplied line's name. Acceptance is not a research result: record the operation_id and continue independent work or end the turn. Its result arrives in a later message. Do not poll or restart the same research because it is pending. Match the returned operation_id to your question. Follow the result's continuation contract if segmented. Collect the needed results before submitting the model; cancel nested research you no longer need through `cancel_reflect` with its operation_id and no bindings. Do not assume a nested Reflect is a helper Run that will be deleted with your own Run.
