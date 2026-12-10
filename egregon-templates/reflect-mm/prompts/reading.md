## Reading

Bank: @BANK_NS@/@BANK@; target UID: @BANK_UID@. Read only through these operation-owned MemoryProjections:

@PROJECTIONS@

Each read binds one projection with --bind memory=memoryprojection:<namespace>/<name>. Read each supplied projection; independent reads may run together. Scope can only narrow that projection.

@READ_METHOD@

@READ_VERBS@ Helpers and nested Reflect use these same supplied projections. Do not use another bank or controller credentials to bypass the boundary.
