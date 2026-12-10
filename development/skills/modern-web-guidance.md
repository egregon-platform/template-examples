---
name: modern-web-guidance
description: |
  Before writing or reviewing HTML/CSS or browser-side JavaScript, search for relevant guidance with recall_extended without time filters, then read the matching guides in full. Not for backend-only, infrastructure, tooling or trivial edits.
---

# Modern Web Guidance

## Search before choosing an implementation

Search for one UI behavior at a time. Describe it in English, usually in 2–5 words: `confirmation modal dialog`, `responsive data table`, `date picker input`. Omit framework, application and file names; split compound tasks into separate searches.

Write:
- `semantic_query`: the behavior you need.
- `bm25_query`: concrete UI/API terms and useful synonyms.
- `rerank_query`: what makes a guide relevant, including important constraints; a short sentence is enough.

```bash
egregon memorybank/%(namespace)s/default/recall_extended \
  --bind memory=memoryprojection:%(namespace)s/default-modern-web-guidance \
  --args '{"semantic_query":"light dismiss modal dialog","bm25_query":"dialog modal dismiss outside closedby","rerank_query":"An accessible modal that closes on outside click and handles focus and keyboard dismissal correctly.","types":["mental-models"]}'
```

Omit `temporal`; do not restrict results by date. Judge matches by their descriptions. If results are weak, rephrase once with a concrete UI noun or synonym. If the topic is not covered, use official documentation rather than unrelated guides. A tool error is not an empty result.

## Read the matching guides

```bash
egregon memorybank/%(namespace)s/default/read_mental_model \
  --bind memory=memoryprojection:%(namespace)s/default-modern-web-guidance \
  --args '{"mental_model_id":"<id-from-search>"}'
```

Read the whole document, including examples, constraints and browser compatibility. For segmented output, continue with `next_offset` and `document_changed_at` until complete. A search card is not the guide.

Read a relevant broader guide, such as accessibility or performance, only when it matters to the task. Reuse sufficient full text already in context; do not search or reread ceremonially.

## Apply and check

Adapt examples to existing components and framework conventions. Preserve user requirements, accessibility and required behavior. Do not expand a local change into an unrelated rewrite or add dependencies or fallback mechanisms without the task's required approval.

Respect the project's browser-support policy. If none is specified, assess support using Baseline Widely Available; check current official documentation when compatibility affects the choice. Do not silently adopt experimental features.

Before finishing, check that the change solves the requested problem and applies the relevant guidance correctly.
