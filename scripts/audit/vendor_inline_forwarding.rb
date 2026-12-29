require 'json'

root = File.expand_path(ARGV.fetch(0))
pin = IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip
raise 'Unexpected intake source revision' unless pin == '15a5a018d11f59d04503b7591ce716d35f2bb565'
$LOAD_PATH.unshift(File.join(root, 'lib'))
require 'lrama'
require 'lrama/pipeline'

JSON.parse(File.read(ARGV.fetch(1))).each_with_index do |source, index|
  grammar = Lrama::Pipeline.new.build_grammar(source, 'forward.y')
  rows = grammar.rules.map { |rule| [rule.lhs.name, rule.rhs.map(&:name), rule.translated_code(grammar)] }
  puts JSON.generate(index: index, rules: rows)
end
