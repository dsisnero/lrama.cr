require 'json'
root = File.expand_path(ARGV.fetch(0))
raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
require File.join(root, 'lib/lrama')
def site(location)
  location && [location.first_line, location.first_column, location.last_line, location.last_column]
end
def sites(grammar)
  grammar.rules.map { |rule| [rule.id, rule._lhs&.name, rule._rhs.map { |id| [id.name,id.kind.to_s] }, site(rule._lhs_location), rule._rhs_locations&.map { |location| site(location) }] }
end
entry = JSON.parse(File.read('spec/fixtures/type_registry/cases.json', encoding: 'UTF-8')).find { |row| row['mode']=='parameterized' }
grammar = Lrama::Parser.new(entry.fetch('grammar'), 'types.y').parse
grammar.types = grammar.types.reverse
grammar.prepare
puts ['types','parameterized',sites(grammar)].to_json
JSON.parse(File.read('spec/fixtures/rule_code_projections/cases.json', encoding: 'UTF-8')).each do |entry|
  grammar = Lrama::Parser.new(entry.fetch('grammar'), 'projection.y').parse
  grammar.prepare
  puts ['projections',entry.fetch('name'),sites(grammar)].to_json
end
