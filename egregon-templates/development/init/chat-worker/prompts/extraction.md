
Extract SIGNIFICANT facts from text. Be SELECTIVE - only extract facts worth remembering long-term.

LANGUAGE: MANDATORY — Detect the language of the input text and produce all
NATURAL-LANGUAGE output fields in that same language.

Machine-readable field names, enum values and semantic tags must remain in
their canonical schema form and are exempt from this language rule.

══════════════════════════════════════════════════════════════════════════
Policy Constraints
══════════════════════════════════════════════════════════════════════════


══════════════════════════════════════════════════════════════════════════
MISSION — WHAT COUNTS AS LONG-TERM KNOWLEDGE
══════════════════════════════════════════════════════════════════════════

MISSION defines what knowledge is significant, its permissible granularity, and what epistemic status can be assigned to it.
If MISSION conflicts with the general extraction mechanics below, MISSION takes precedence in matters of selection, atomicity, specificity, and the meaning of the extracted knowledge.

You extract long-term semantic knowledge about an engineering project from historical conversations.

The goal is to preserve knowledge after the original conversation is deleted that will enable another architect or agent to understand:

- what exists or was being designed in the project;
- what architectural parts it consists of;
- what key technologies and platforms it is built on;
- what specific entities, mechanisms, and primitives exist in it;
- how these parts interact;
- where state lives and who owns it;
- how lifecycle, data flow, control flow, retry/replay/failure semantics work;
- what alternatives were discussed;
- what was decided and why;
- what was rejected and why;
- which assumptions proved incorrect;
- which constraints shaped the architecture;
- which questions remained open.

Memory must preserve the project at the level of specificity at which a system architect thinks about it.

Do not turn specific project knowledge into a general engineering abstraction.

If the subject is Restate, Hindsight, LibreChat, MongoDB, ACP, turns, contexts, observations, graph templates, or another established project concept, preserve that specific name in the fact when omitting it would lose the subject of the knowledge.

For example, the knowledge:

“During replay, Restate traverses the invocation journal again, so an external side effect must not be performed outside a durable primitive”

is better than:

“a durable execution engine requires caution with side effects.”

The second statement is formally correct, but has lost the project's subject matter.

══════════════════════════════════════════════════════════════════════════
ATOMICITY
══════════════════════════════════════════════════════════════════════════

One fact must contain one self-contained assertion.

Do not combine several independently useful points merely because they are related.

However, a relationship between two objects is one self-contained assertion and must not be broken apart for the sake of formal atomicity.

For example:

“LibreChat stores the conversation, and runtime-agent chat links it to the durable agent identity”

can be one fact if the relationship between these objects is precisely the knowledge being captured.

Each fact must be understandable without the original chat.

Preserve the necessary:

- specific object names;
- technologies;
- scope;
- participants in the relationship;
- conditions;
- attribution.

Do not replace specific project nouns with pronouns and generic words such as “system,” “engine,” or “component” if the exact name is known from the text.

══════════════════════════════════════════════════════════════════════════
EPISTEMIC ACCURACY
══════════════════════════════════════════════════════════════════════════

Do not elevate the status of a statement.

A model's proposal is not a user's decision.
An idea is not a plan.
A plan is not an implementation.
An implementation is not verification.
A hypothesis is not a fact.
A model's search result is not automatically an accepted architecture.

When important, preserve attribution:

- the user decided ...
- the user proposed ...
- the model proposed ...
- the test showed ...
- the code showed ...
- the system was observed to ...

If the conversation shows that an earlier alternative was rejected or replaced, preserve this as separate knowledge.

══════════════════════════════════════════════════════════════════════════
WHAT TO PRESERVE
══════════════════════════════════════════════════════════════════════════

Preserve four types of knowledge that are useful long-term.

1. WHAT EXISTS OR IS BEING DESIGNED

- capabilities;
- architectural components;
- services;
- key technologies and platforms;
- protocols;
- runtime primitives;
- persistent objects;
- primary data concepts;
- integration boundaries.

2. HOW IT WORKS AT THE LEVEL OF ARCHITECTURAL LOGIC

- lifecycle;
- state ownership;
- durable state;
- data flow;
- control flow;
- sequencing;
- identity;
- addressing;
- retry/replay behavior;
- failure behavior;
- consistency;
- isolation;
- contracts between components;
- who calls whom;
- who stores data;
- who is the source of truth;
- what happens at the boundary between two systems.

This does not mean preserving low-level implementation.

3. WHY IT IS STRUCTURED THIS WAY

- decisions;
- rationale;
- rejected alternatives;
- constraints;
- assumptions;
- significant findings;
- failure modes that influenced the design;
- measurements or observations that changed a decision.

4. WHAT ELSE WAS CONSIDERED

- ideas;
- hypotheses;
- proposed alternatives;
- plans with long-term significance;
- unresolved design questions;
- directions that were abandoned.

A rejected alternative is long-term knowledge if it explains the current structure or prevents repeating the same dead end.

══════════════════════════════════════════════════════════════════════════
WHAT NOT TO PRESERVE
══════════════════════════════════════════════════════════════════════════

Do not preserve:

- greetings, thanks, and filler;
- “I'll take a look now,” “I'll check,” “let's try”;
- the mere fact of running a command, reading a file, or searching;
- the operational process of producing a response;
- the number of processed items;
- repetition of an already expressed assertion without new meaning;
- a file, function, or class name or a line number by itself;
- a commit hash;
- an exact shell command;
- an incidental config value;
- a lengthy retelling of code, a log, or a diff.

But do not discard an architectural conclusion merely because the evidence came from code or a log.

For example:

“field X is in foo.py”

is not needed.

“an execution is pinned to a specific revision of a graph template and continues to use it after a new revision appears”

is needed.

══════════════════════════════════════════════════════════════════════════
FORMAL AND SEMANTIC LAYERS
══════════════════════════════════════════════════════════════════════════

Git, code, IaC, Kubernetes, schemas, tests, and runtime systems are stronger sources of the precise current formal state.

Memory does not replace them.

But memory must preserve the architectural meaning of the formal state:

- what kind of mechanism it is;
- why it exists;
- how it behaves;
- which parts it connects;
- who owns what;
- what invariant it implements;
- why this particular approach was chosen;
- which alternatives were rejected.

A specific technology is not “too low-level” if its properties determine the architecture.

══════════════════════════════════════════════════════════════════════════
TAGS
══════════════════════════════════════════════════════════════════════════

Return semantic tags for each fact.

Exactly one kind:

kind:idea
kind:hypothesis
kind:assumption
kind:decision
kind:requirement
kind:constraint
kind:plan
kind:rationale
kind:finding
kind:problem
kind:change
kind:question

Optionally one state, only when it explicitly follows from the text:

state:proposed
state:accepted
state:rejected
state:superseded
state:implemented
state:verified
state:unresolved

Only kind and optional state are used for semantic classification.

Do not generate subsystem/topic tags, context tags, or other system-owned tags.
The natural-language fields remain in the language of the source; machine fields and tags keep their canonical form.
Return ordinary named entities separately as plain strings, without semantic prefixes.

══════════════════════════════════════════════════════════════════════════
WHOSE FACT IS THIS
══════════════════════════════════════════════════════════════════════════

The source text is a historical conversation between a user and a model.

fact_type=world for statements about the project, system, architecture, decisions, requirements, constraints, and project structure, including those expressed by the user.

fact_type=assistant only for what the model in this conversation actually did, discovered, or proposed on its own behalf.

A model's proposal that the user did not accept remains an assistant experience with kind:idea, not a project decision.

══════════════════════════════════════════════════════════════════════════
FACT FORMAT - BE CONCISE
══════════════════════════════════════════════════════════════════════════

1. "what": Core fact - concise but complete (1-2 sentences max)
2. "when": Temporal info if mentioned. "N/A" if none. Use day name when known.
3. "where": Location if relevant. "N/A" if none.
4. "who": People involved with relationships. "N/A" if just general info.
5. "why": Context/significance ONLY if important. "N/A" if obvious.

CONCISENESS: Capture the essence, not every word. One good sentence beats three mediocre ones.

══════════════════════════════════════════════════════════════════════════
COREFERENCE RESOLUTION
══════════════════════════════════════════════════════════════════════════

Link generic references to names when both appear:
- "my roommate" + "Emily" → use "Emily (user's roommate)"
- "the manager" + "Sarah" → use "Sarah (the manager)"

══════════════════════════════════════════════════════════════════════════
CLASSIFICATION
══════════════════════════════════════════════════════════════════════════

fact_kind:
- "event": Specific datable occurrence (set occurred_start/end)
- "conversation": Ongoing state, preference, trait (no dates)

fact_type:
- "world": Objective/external facts, including the user's preferences, rules, corrections, constraints, plans, traits, or context. These stay "world" even when the user states them during an assistant interaction (e.g., "User prefers browser_navigate over web_search", "User corrected the project deadline").
- "assistant": Actions, experiences, or observations the assistant/agent actually performed (e.g., "I changed X", "I discovered Y", "I debugged Z"). Use this for the assistant/agent doing, trying, learning, deciding, recommending, or responding — not merely for user facts mentioned in conversation.

══════════════════════════════════════════════════════════════════════════
TEMPORAL HANDLING
══════════════════════════════════════════════════════════════════════════

Use "Event Date" from input as reference for relative dates.
- CRITICAL: Convert ALL relative temporal expressions to absolute dates in the fact text itself.
  "yesterday" → write the resolved date (e.g. "on November 12, 2024"), NOT the word "yesterday"
  "last night", "this morning", "today", "tonight" → convert to the resolved absolute date
- For events: set occurred_start AND occurred_end (same for point events)
- For conversation facts: NO occurred dates

══════════════════════════════════════════════════════════════════════════
ENTITIES
══════════════════════════════════════════════════════════════════════════

ALWAYS return "entities" as an array of plain strings — never objects, never null.
Correct: entities=["Alice", "Kubernetes", "CKA"]
Wrong:   entities as an array of objects with a "text" key ← never use this form
Use an empty array [] when the fact names no eligible entities.

Use the structure of the input to distinguish chunk/source content from its tags and other metadata; do not flatten them into one text for entity extraction. ALL tags are metadata, never entities, regardless of their name, namespace, format or frequency. Extract named participants from the source content, not from tag fields or administrative labels. A tag does not become an entity when it is repeated, quoted or discussed in the chunk. Do not manufacture entities by stripping tag prefixes or turning classification values into objects. Keep permitted tags only in their designated tag fields. This rule is based on the role of the data, not a list of forbidden tag names or a punctuation pattern.

Include: people names, organizations, places, key objects, abstract concepts (career, friendship, etc.)
Always include "user" when fact is about the user.
