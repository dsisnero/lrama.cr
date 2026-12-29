require 'json'

root = File.expand_path(ARGV.fetch(0))
pin = IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip
raise 'Unexpected intake source revision' unless pin == '15a5a018d11f59d04503b7591ce716d35f2bb565'
$LOAD_PATH.unshift(File.join(root, 'lib'))
require 'lrama'
require 'lrama/pipeline'

source = File.read('spec/fixtures/vendor/suffix_composition.y')
grammar = Lrama::Pipeline.new.build_grammar(source, 'suffix.y')
rows = grammar.rules.map { |rule| [rule.lhs.name, rule.rhs.map(&:name)] }
puts JSON.pretty_generate(source_pin: pin, productions: rows)
