# Source characterization only: this does not claim native unit elimination.
require 'json'
root = File.expand_path(ARGV.fetch(0))
raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
$LOAD_PATH.unshift(File.join(root, 'lib'))
require 'lrama'
require 'lrama/pipeline'

source = File.read('spec/fixtures/vendor/tables/metadata.y')
[nil, '', 'true', 'false', 'invalid'].each do |value|
  text = value.nil? ? source : source.sub('%%', "%define lr.eliminate-unit-rules #{value}\n%%")
  pipeline = Lrama::Pipeline.new
  grammar = pipeline.build_grammar(text, 'metadata.y')
  states = pipeline.compute_states(grammar)
  begin
    ordinary = Lrama::Context.new(states)
    preserved = Lrama::Context.new(states, preserve_unit_rules: true)
    unit_states = states.states.select do |state|
      rule = state.default_reduction_rule
      rule && state.term_transitions.empty? && state.nterm_transitions.empty? && state.reduces.size == 1 && ordinary.yyunit[rule.id + 1] == 1
    end.map(&:id)
    destinations = ->(table) { (table.yytable.select(&:positive?) + table.yydefgoto).uniq.sort }
    puts JSON.generate(value: value, unit_states: unit_states, optimized_destinations: destinations.call(ordinary),
                       preserved_destinations: destinations.call(preserved), yyunit: ordinary.yyunit)
  rescue => error
    puts JSON.generate(value: value, error: error.message)
  end
end
