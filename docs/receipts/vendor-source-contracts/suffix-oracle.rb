require "json"
require "lrama"
require "lrama/pipeline"
source = File.read(ARGV.fetch(0))
expanded = source.sub("terminated(X, ';')*", "list(terminated(X, ';'))").sub("preceded('=', A)?", "option(preceded('=', A))").sub("delimited('(', A, ')')+", "nonempty_list(delimited('(', A, ')'))")
grammars = [source, expanded].map { |text| Lrama::Pipeline.new.build_grammar(text, "suffix.y") }
rules = grammars.map { |g| g.rules.map { |rule| [rule.lhs.id.name, rule.rhs.map { |s| s.id.name }, rule.translated_code(g)] } }
raise "suffix expansion differs" unless rules[0] == rules[1]
puts JSON.pretty_generate(source_pin: "15a5a018d11f59d04503b7591ce716d35f2bb565", equivalent: true, rules: rules[0].size)
