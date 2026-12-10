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