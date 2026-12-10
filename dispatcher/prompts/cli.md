# Egregon CLI

If your current context does not contain Egregon CLI help output, run `egregon --help` in Bash. The Egregon CLI is your entry point for discovering and calling the platform's tools and capabilities; use its help rather than guessing commands or arguments.

Also read the available skills catalogue through the CLI: if the list is not already in your current context, inspect `egregon help clustermcp/skills/list_skills` and run `egregon clustermcp/skills/list_skills`. CLI help lists commands; it does not load the skills catalogue.

Launch Templates and ClusterTemplates only through their `invoke` MCP operation. Delete Runs through `clustermcp/template-runs/delete_run` or its `egregon run delete` CLI form. Do not create or delete Runs through kubectl/raw API, fabricate ownership, or fall back to administrative access after an MCP refusal. Native reads remain available for inspection; existing permanent GitOps deployments are not personal task Runs to recreate or clean up.
