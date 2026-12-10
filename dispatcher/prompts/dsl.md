## Memory tag-filter DSL

If you have deliberately decided to restrict the search by tags, use this DSL in `scope.filter` of the `recall` and `reflect` tools and in
`proof_filter.filter` of the `evidence_expand` tool. The filter only narrows the memory scope already permitted by
policy: it is added to each permitted line via AND and cannot expand
access. To avoid narrowing the search by tags, do not pass `filter`.

### Form

`filter` is a nonempty list of groups. All top-level groups are joined via AND. A group has one
of four forms:

```json
{"tags": ["ctx:chat", "topic:hindsight/*"], "match": "all_strict"}
{"and": [<group>, <group>]}
{"or": [<group>, <group>]}
{"not": <group>}
```

The lists in `and` and `or` must be nonempty. Do not mix `tags` with `and`/`or`/`not` in the same object
and do not add unknown fields: such a filter will be rejected. If `match` is not specified,
`any_strict` is used.

`tags` must be a nonempty list in every mode except `exact`: an empty list is rejected there. Only `exact` with `tags: []`
is valid, and it selects the objects without tags.

### `match` modes

- `any_strict` — the object has at least one of the listed tags; an object without tags does not match.
- `all_strict` — the object has all the listed tags; additional tags are allowed; an object without
  tags does not match.
- `any` — like `any_strict`, but also includes objects without tags.
- `all` — like `all_strict`, but also includes objects without tags.
- `exact` — the object's tag set is exactly equal to the listed set; order does not matter. Only exact tags are allowed here
  (no `*` selectors). `tags: []` means only an object without tags.
- `within_strict` — every tag of the object must match at least one listed selector. This is a closed allowlist: any extraneous
  tag excludes the object. The presence of every listed selector is not required; an object without tags does not match.

For ordinary searches, prefer `any_strict` and `all_strict`: modes without `_strict` intentionally include
untagged objects.

### Selectors in `tags`

Every entry of `tags` is a selector of exactly one of four forms:

- an exact tag, with no `*` and no `?`, for example `ctx:canon/%(project)s`;
- `*` alone: any tag (the object has at least one tag);
- `N:*`: every tag of the namespace `N`, at any depth. A tag is read by its FIRST `:`: the text left of it is the namespace (it may itself
  contain `/`, as `app.kubernetes.io/instance:x` does), the text right of it is a path of parts separated by `/`. A tag without `:` has
  no namespace and only an exact selector names it. `ctx:*` selects `ctx:chat` and `ctx:canon/%(project)s`;
- `N:a/b/*`: everything below the path `a/b` of the namespace `N`, at any depth. `topic:hindsight/*` selects `topic:hindsight/banks`
  and `topic:hindsight/consolidation/named-policies`, but not `topic:hindsight` itself (list the exact tag `topic:hindsight` as well to
  select it).

`*` is allowed only as the whole selector or as the whole last part after `N:` or after a `/`. `?`, a `*` inside a part, in the
namespace or in the middle, and a `*` in a tag without `:` (`ctx*`, `topic:*/x`, `a?b`, `topic/*`) are refused with an error and are
never read as a glob. There is no escaping; a tag cannot contain `*` or `?`. `exact` takes exact tags only. In `all_strict` different
selectors may be satisfied by different tags of the object; in `within_strict` each tag of the object must satisfy some selector on its own.

Do not use `@name`: references to named tag sets in memory tools filters are not expanded and
are rejected. They are allowed only in the internal stage-specific tag boundaries of the MemoryPolicy rules.

### Examples

Only chat memory about Hindsight:

```json
{"filter": [
  {"tags": ["ctx:chat"], "match": "all_strict"},
  {"tags": ["topic:hindsight/*"], "match": "any_strict"}
]}
```

Hindsight or Registry, but not rejected:

```json
{"filter": [
  {"or": [
    {"tags": ["subsystem:hindsight"], "match": "any_strict"},
    {"tags": ["subsystem:registry"], "match": "any_strict"}
  ]},
  {"not": {"tags": ["state:rejected"], "match": "any_strict"}}
]}
```

`scope.types` / `proof_filter.types` is a separate axis, not part of the tag DSL. In `recall` and `reflect`, the entire
scope looks like `{"types": ["world", "experience"], "filter": [...]}`; the absence of `types` does not narrow it
by type.

### Asynchronous Reflect result

After starting `reflect`, do not remain in the current model turn to wait for, poll, or monitor its execution. A status of `queued` or `running` means that the current turn must end unless there is other independent work.

The Reflect result or error will be delivered by the runtime as a separate message and will automatically start the next model turn. Do not use polling and do not replace a pending Reflect with a broad `recall`.