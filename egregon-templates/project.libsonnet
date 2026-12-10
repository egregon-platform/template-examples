// Installation inputs. Templates carry this object as the string extVar `project`.
local config = std.parseJson(std.extVar('project'));
local repoName = std.split(config.repository, '/')[1];
config + {
  workspace:: std.extVar('workspace'),
  source: { url: 'https://github.com/zefir01/egregon-examples.git', revision: 'main' } + std.get(config, 'source', {}),
  memoryTemplate(name):: config.namespace + '-' + name,
  // Preserve source paths while replacing deployment addresses in inherited prompts.
  prompt(text)::
    local protected = std.strReplace(text, 'egregon-templates/development/', '__DEVELOPMENT_SOURCE__/');
    local rendered = std.foldl(function(s, pair) std.strReplace(s, pair[0], pair[1]), [
      ['clustertemplate/reflect-low-helper-namespaced/', 'clustertemplate/' + config.namespace + '-reflect-low-helper-namespaced/'],
      ['development/', config.namespace + '/'],
      ['`development`', '`' + config.namespace + '`'],
      ["NAMESPACE='development'", "NAMESPACE='" + config.namespace + "'"],
      ['ctx:canon/egregon', 'ctx:canon/' + config.project],
      ['ctx:reality/egregon', 'ctx:reality/' + config.project],
      ['$EGREGON_RUNTIME_WORKDIR/ai-platform', '$EGREGON_RUNTIME_WORKDIR/' + repoName],
      ['Accepted Egregon Canon/Reality', 'Accepted project Canon/Reality'],
      ['accepted Egregon Canon', 'accepted project Canon'],
    ], protected);
    std.strReplace(rendered, '__DEVELOPMENT_SOURCE__/', 'egregon-templates/development/'),
  prompts(parts):: local owner = self; { [k]: owner.prompt(parts[k]) for k in std.objectFields(parts) },
}
