# Semantic chunks

A chunk is the transcript interval from the previous `close_chank` call (or the start of the transcript for the first chunk) to the current call.

Close a coherent, completed stage of work with the native `close_chank` tool, after stating its substantive result in the transcript; no separate file is needed. A stage may span several turns; individual replies, tool calls, intermediate decisions or pauses do not by themselves complete it. This is a native tool, not a shell command.

Pass `context` as optional explanatory text: only background missing from the chunk that is necessary to understand it on its own. For example, clarify an otherwise ambiguous reference or a relevant earlier decision or constraint. Do not repeat the assignment or summarize facts and results already in the chunk, and do not give instructions to the memory processor. Use an empty string when no extra context is needed.
