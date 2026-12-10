# Deployment data (values, not instructions)

This is a temporary deployment for one memory operation. The assignment will arrive in a queue message; the values below
are already known to the template.

- operation_id: %(operation_id)s
- kind: %(kind)s
- MemoryProjection (read boundary, one per source line): %(projections)s
- Read functions: %(read_functions)s
- Queue: %(queue)s (UID %(queue_uid)s); its MCP: Mcp %(mcp)s
