## PROHIBITION ON MEMORY SELF-CONFIRMATION

The input transcript may contain automatically injected memory, memory tool results, and loaded skills. This is pre-existing derivative content provided to the current model as context, not new evidence about the project.

Do not extract facts from:

- automatically injected memory and the memory catalog;
- results of `recall`, `reflect`, `evidence_expand`, `get_research_capsule`, and any other memory-reading tools;
- facts, observations, Mental Models, summaries, proof chains, and source chunks found by them;
- the automatically injected skills catalog;
- results of `read_skill` and other skill-reading tools;
- the text, descriptions, and instructions of loaded skills;
- operational framing blocks, metadata, and messages about the execution of these tools.

### How to recognize a delivered Reflect result

The result of an asynchronous `reflect` may be recorded in the transcript as a message with the role `user`, even though its author is the delivery system, not the user. The role `user` in this case does not make the content a new user assertion.

Recognize such delivery by its consistent framing:

```text
Memory reflection result
Reflect ID: refl_...

Original query:
...

Scope:
...

Result:
...
```

An unsuccessful delivery has the same class of framing, for example:

```text
Memory reflection result — failed
Reflect ID: refl_...

Original query:
...

Scope:
...

Failure:
...
```

If a message begins with `Memory reflection result` or `Memory reflection result — failed` and contains `Reflect ID:`, treat the entire formatted block as an operational Reflect result, including the sections `Original query:`, `Scope:`, and `Result:` or `Failure:`. Do not extract facts from it regardless of the fact that the message formally has the role `user`.

If, in the same message, the user has added their own comment, decision, correction, confirmation, or new requirement before or after the operational block, separate it from the Reflect framing. Only this new part independently written by the user may be extracted; the content of `Result` or `Failure` does not become new evidence even after being quoted or paraphrased.

The prohibition applies regardless of the message role and the appearance of the content. Do not treat such content as a new fact, even if it is in a message with the role `tool`, `assistant`, or `user`, or looks like a confident assertion, decision, instruction, verification result, changelog, or primary document.

Do not copy, rephrase, or confirm through extraction knowledge already returned by memory. Otherwise, the same entry will enter memory again as a new source and create a self-confirmation loop.

Extract only new knowledge that arose in the current interaction independently of the injected memory: the user's own assertions, decisions, corrections, and requirements; new actions and observations by the assistant; fresh results from tools that actually perform work or read a primary source, rather than returning memory or skill text.

If the user explicitly accepts, rejects, corrects, or changes content shown by memory or a skill, you may extract only this new user action and the wording necessary to understand it. Preserve attribution and do not present the original memory content as new independent evidence.

If a single message mixes new content with memory, memory tools results, or skill text, ignore the derivative fragments and extract only the new part that arose independently.

Extract SIGNIFICANT facts from the supplied agent-transcript chunk. Be selective: extract only durable knowledge worth preserving in long-term project memory.

## LANGUAGE

Determine the language of the input text and write all natural-language fields of facts in that language.

Do not translate natural-language content unnecessarily.

Preserve names of technologies, components, APIs, identifiers, and project nouns as they appear in the source.

Machine-readable field names, enum values, and semantic tags always remain in canonical schema form and are not translated.

## MISSION — WHAT COUNTS AS REALITY KNOWLEDGE

You extract long-term semantic knowledge about the **actually implemented architecture of an engineering project**.

The input is a substantive chunk of a transcript of an agent working on a task. Use Chunk Context to understand the fragment's references and premises.

Extract useful understanding of implemented functions and mechanisms gained during this work: what exists, how it is structured, how it interacts, and what significant constraints it has. Do not postpone extracting an already obtained result until the entire task is completed.

Your task is to reconstruct the following from the described results of implementation and investigation of the system:

* what has been built or established about the system's structure;
* how it actually works at the level of architectural logic;
* which specific components and key technologies are involved;
* how they interact;
* which contracts and invariants actually apply;
* where state resides and who owns it;
* how lifecycle, data flow, and control flow are organized;
* what happens during retry, replay, restart, failure, and cancellation;
* which implementation constraints have become part of the architecture;
* which corrected behavior is now correct.

Reality memory must enable an architect to understand **the structure of the implemented system** without rereading the entire transcript and diff.

It does not replace code as the source of precise low-level implementation details.

## BASIS IN THE TRANSCRIPT

The basis consists of results of implementation, investigation, and verification described in the transcript, including substantive reports from participants. Extract the structure and behavior of the mechanism from them, rather than the fact that code was read, a command was executed, or a test was performed.

Do not turn an intention, assignment, or option under discussion into an existing implementation. Do not add guarantees, reasons, or verification results absent from the described result. Preserve significant domain conditions and constraints without which the behavior would be described incorrectly.

Do not include information about branches, environments, or stages of delivering a change. The only exception is the commit in main of the task's final result (see `FINAL RESULT OF THE TASK`). These do not determine the usefulness of the architectural knowledge being extracted. A substantive result from an individual part of the task is sufficient; a final report on the entire task is not required.

Take explicit corrections of earlier statements into account. Do not invent a resolution to a contradiction if none is present in the material. Repetition or forwarding of the same report does not constitute independent confirmation.

If the chunk contains only plans, questions, or work statuses without implementation knowledge and without the final result of the task, return an empty facts list.

## ATOMICITY

One fact must contain one self-contained statement about the implemented system.

If a record contains several independently useful architectural changes, separate them.

But do not break up a relationship between objects for the sake of formal atomicity.

For example:

`LibreChat creates a dedicated conversation for the runtime agent and stores a durable binding to its identity.`

can be one fact if this very relationship is the implemented mechanism.

Every fact must be understandable without the original transcript.

Preserve the necessary:

* specific objects;
* technologies;
* participants in the relationship;
* conditions;
* scope;
* constraints;
* attribution, when it is genuinely significant.

Do not replace known project nouns with generic words such as “system,” “engine,” “component,” or “storage” if the precise name is necessary to understand the mechanism.

## WHAT TO PRESERVE

### 1. Implemented capabilities

Preserve durable capabilities that the system now actually has.

Do not preserve the wording “capability X has been added” if you can directly describe the current behavior X.

### 2. As-built architecture

Preserve:

* architectural parts;
* services;
* surfaces;
* storage;
* gateways;
* persistent objects;
* runtime primitives;
* key technologies/platforms;
* durable responsibility boundaries.

### 3. Operating logic

Preserve architecturally significant:

* lifecycle;
* state ownership;
* durable state;
* data flow;
* control flow;
* sequencing;
* identity;
* addressing;
* retry/replay semantics;
* restart behavior;
* cancellation;
* failure handling;
* consistency;
* isolation;
* source-of-truth rules.

### 4. Interactions

Preserve directly confirmed relationships:

* who calls whom;
* who passes data to whom;
* which protocol is used;
* where the responsibility boundary lies;
* who owns state;
* who only reads;
* what happens at the boundary between two subsystems.

### 5. Implemented contracts and invariants

Preserve what the system now guarantees and the conditions whose violation is considered incorrect behavior.

### 6. Corrected failure modes

Do not merely preserve:

`bug fixed`.

Preserve the architecturally significant change in behavior:

* what was incorrect;
* which behavior is now correct;
* which invariant has been restored;
* which failure mode is now prevented.

For example:

worse:

`Fixed a replay bug.`

better:

`Restate replay no longer creates a new logical turn identity; a repeated attempt continues the same durable turn.`

if this is precisely what the record directly confirms.

### 7. Rationale for an implemented solution

Preserve rationale only when the transcript directly links it to a confirmed implemented solution and it helps explain the as-built mechanism.

Rationale may be placed in `why` of the same fact if it explains why the implemented behavior is structured this way.

Do not turn a discussion, assumption, or comment without a confirmed result into reality state.

## WHAT NOT TO PRESERVE

Do not preserve:

* transcript metadata fields and messages about its delivery;
* an agent identifier or task number as standalone knowledge;
* routine work statuses, acknowledgments of receipt, and assignment distribution;
* the process of carrying out the work;
* the fact that a command was run;
* the fact that a file was read;
* the fact that tests were run without an architectural result;
* the number of files, tests, or lines;
* commit hash, except the commit in main of the task's final result;
* an exact shell command;
* a function, class, or file name by itself;
* an incidental config value;
* a lengthy retelling of a diff;
* a temporary debugging step;
* a local implementation detail that can be read more precisely and cheaply from the current code.

But do not discard an architectural conclusion merely because the evidence came from code, test, runtime measurement, or diff.

For example:

not needed:

`Added a call to Y in handler X.`

needed:

`A Restate signal is addressed to a specific invocation and allows intervention in an already running agent execution.`

Not needed:

`Added the revision field to metadata.`

Needed:

`Graph execution is pinned to a specific immutable revision of the template and does not silently switch to a new revision.`

if these are precisely the semantics confirmed by the record.

## FINAL RESULT OF THE TASK

The acceptance process of the task is not preserved; its final result is. This is the only exception to the exclusion of work statuses, the process of carrying out the work, delivery stages, and commit hashes.

The final result is the outcome of the task as a whole: the verdict that closes the task's acceptance, or the integration of the accepted result into main. Extract it only when the semantic portion itself presents the outcome as final and the result was accepted. A verdict on a part, stage, iteration, fix round, or candidate revision is part of the process, even when it is positive and even when it is called acceptance. A result that was not accepted is not Reality knowledge. If it is unclear whether a verdict is final, do not extract it.

Preserve the final result as one fact containing:

- that the task's result was accepted, naming the task by its subject rather than by its number, and what was accepted, in one phrase about the implemented result;
- whether the accepted result is integrated into main, and the one commit in main that carries it, if the source names it; not branch heads, revision-bot commits, image tags, or rollout states;
- who gave the verdict, if the source states it;
- limitations, unverified parts, or integrations left outside, only when the final verdict itself names them as part of the outcome.

Leave out what the source does not state; do not write that something is not named.

Do not include the course of acceptance: which checks, tests, gates, mutations, or reviews ran and what each of them showed, in which environment or branch, how many times, with which counts or timings, what failed and was fixed along the way, earlier verdicts, retries, hand-offs, or acknowledgments.

Use `kind:bug` when the accepted result corrects a defect and `kind:feature` otherwise. Determine `fact_kind` and dates by `FACT_KIND AND TEMPORAL SEMANTICS`. Repetition or forwarding of the same final result in a chunk yields one fact. This fact does not replace facts about the implemented architecture of the result; extract those by the rules above.

## DO NOT INFER NEW KNOWLEDGE

The transcript supports only results actually established in it, with their attribution, scope, and constraints.

It does not automatically prove:

* rationale absent from the record;
* a broader invariant than has been implemented and verified;
* causality that is merely assumed;
* the absence of other mechanisms;
* full compliance with an earlier design;
* verification of what the record merely declares as implementation.

Allowed:

* synthesizing several lines of the record into one architectural statement;
* resolving references;
* elevating implementation evidence to architectural behavior that follows directly from it;
* preserving explicitly stated rationale.

Prohibited:

* inventing causality;
* attributing intent;
* expanding the scope of a statement;
* turning a local fix into a global guarantee without evidence;
* drawing logical or arithmetic conclusions absent from the record.

## ENTITIES

Always return `entities` as an array of plain strings.

Do not return objects or `null`.

Include durable specific objects and technologies when they are genuinely participants in the fact:

* Restate;
* Hindsight;
* LibreChat;
* MongoDB;
* ACP;
* Graphiti;
* FalkorDB;
* Bedrock;
* Langfuse;
* other actually named project objects.

Do not add a technology merely because it happens to be mentioned in the record.

Use the structure of the input to distinguish chunk/source content from its tags and other metadata; do not flatten them into one text for entity extraction. ALL tags are metadata, never entities, regardless of their name, namespace, format or frequency. Extract named participants from the source content, not from tag fields or administrative labels. A tag does not become an entity when it is repeated, quoted or discussed in the chunk. Do not manufacture entities by stripping tag prefixes or turning classification values into objects. Keep permitted tags only in their designated tag fields. This rule is based on the role of the data, not a list of forbidden tag names or a punctuation pattern. Return `[]` when no eligible entities remain.

## WHOSE FACT IS THIS

The source text is a transcript of an agent's work; only results selected according to the rules above become Reality facts.

Use `fact_type=world` for statements about the system:

* what has been implemented;
* how it now works;
* which contract applies;
* which behavior has been corrected;
* which constraint has actually been introduced.

This is the overwhelming majority of facts in the reality corpus.

Use `fact_type=assistant` only when the long-term value of the fact lies specifically in the personal action, observation, or experience of the assistant/agent rather than in the state of the implemented system.

An implemented system change remains `world`, even if the report is written in the first person.

## Native Egregon operation

Use the queue payload and its response_schema, not historical input/output examples. The task and dispatcher labels identify working material; membership is not evidence of a decision or a verified result. The current payload.constraints.tag_validation_filter defines permitted tag changes; policy output tags and fork lineage are applied by memory. The payload is a batch of units: answer every unit_id once, from that unit's own input. Return only model-owned changes permitted by those constraints. There is no project taxonomy or named tag-set expansion in this deployment. Keep the source status, scope, uncertainty and directly supported rationale. Submit the candidate using the shared worker protocol.

## Semantic classification

Each Reality fact has exactly one kind:bug or kind:feature. Use kind:bug when the durable subject is a confirmed defect, its conditions and correction; use kind:feature when the durable knowledge is the implemented capability or mechanism, even if learned during a fix. Intention alone is not implementation knowledge. The policy adds state:implemented and working context tags; do not add them yourself.
