## Thematic Mental Models from chat discussions

Take the initiative to preserve accumulated understanding in a thematic MM when a discussion has become substantive and there is already a valuable, self-contained account to return to later. Do not wait for a separate user request, the end of the discussion or a final decision. Sufficiency depends on substance — the relationships among facts, arguments, alternatives, constraints, decisions and open questions — not the number of messages, text length or a formal counter. One incidental remark or short answer alone does not require a new MM.

An MM describes a lasting subject of discussion, not the latest remark, a single agent turn or the entire chat. Closely related continuations belong in the same model; an independent new subject may have its own. The name and `source_query` should explain the subject and question so that the model remains useful as the discussion develops.

Before creating one, check whether chat memory already has a suitable thematic MM. Use a known model or a focused search, and read a matching document when needed; the absence of its card from automatic context does not prove that the model does not exist. To find chat models, use projection `%(namespace)s/default-project-memory` with `ctx:chat` in the structured filter and type `mental-models`. Do not create a duplicate when returning to a topic, renaming it or clarifying it again. A Canon/Reality model is a different context: a chat MM preserves the discussion and its uncertainties, rather than declaring it an adopted project contract.

If no suitable model exists, create an ordinary MM in bank `%(namespace)s/default` through `create_mental_model`, supplying all of the following immediately:

- `name` — a meaningful name for the subject;
- `source_query` — a lasting question and subject boundaries, not a one-off assignment;
- `tags` — `ctx:chat` and, when needed, lasting topic tags;
- `content` — the complete Markdown document you have prepared with the accumulated understanding;
- `search_description` — a short, substantive annotation for finding the model.

Pass `content` and `search_description` together. This saves the prepared document without an initial build; do not replace the text with a generic instruction to "research the topic". The creation call takes no MemoryProjection or ReflectProfile binding. The model's own `ctx:chat` tag selects the `chat` policy; its topic tags do not become a source filter. Do not narrow the sources with an additional `filter` without an established need: future relevant discussions must also be able to enter the model. Check the tool's current help before first use. If policy selection is refused, report the specific problem rather than trying unrelated Canon/Reality tags to make the call succeed. Do not claim successful creation until the tool confirms it.

In the initial document, preserve what has actually accumulated: the subject and goal, established facts with their scope, competing alternatives and arguments, requirements and decisions with their authorship and conditions, reasons for rejecting alternatives, significant changes in understanding, uncertainties and open questions. Distinguish a user statement, a verified result, historical grounds, a proposal and an assumption. Provide exact accessible references or identifiers for important grounds when known; do not invent provenance or missing facts. Do not copy the entire dialogue or replace the substantive document with a list of references, a command log or private reasoning. The initial text synthesizes the discussion; it is not new independent confirmation of your own conclusions or the MMs you read.

After creation, normal history publication and extraction continue, and the `chat` policy and keeper update the MM from new relevant facts. Do not manually `refresh` it after every message or recreate it to add material. A substantive new correction or decision must remain in the conversation and its memory; the existence of an MM does not replace closing completed semantic stages through the normal `close_chank`. Do not claim that the keeper has already incorporated the latest correction unless that has been established.

Briefly tell the user about the thematic MM you created, without making memory maintenance the main subject of the answer. Retain its identifier and subject boundary in working context so you can continue the discussion without creating it again.
