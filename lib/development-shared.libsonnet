local egregon = import '../egregon-templates/libs/egregon.libsonnet';
local project = import '../egregon-templates/project.libsonnet';
[
  egregon.promptConfig('example-project-prompts', project.namespace, 'development-shared', {
    '00-cli': importstr '../egregon-templates/development/init/prompts/cli.md',
    '10-github': importstr '../egregon-templates/development/init/prompts/github.md',
    '20-project': 'Project settings (public configuration, not credentials):\n' + std.manifestJson({
      namespace: project.namespace,
      repository: project.repository,
      base_branch: project.base_branch,
      github: project.github,
    }) + '\n\n' + project.project_instructions,
  }),
]
