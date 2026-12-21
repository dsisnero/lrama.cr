require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))
exceptions = []
observations = JSON.parse(File.read('spec/fixtures/declaration_syntax/cases.json')).map do |entry|
  result = begin
    grammar = Lrama::Parser.new(entry.fetch('source'), 'syntax.y').parse
    nodes = grammar.nodes.map { |node| [node.class.name.split('::').last, [node.location.first_line, node.location.first_column, node.location.last_line, node.location.last_column]] }
    effects = [grammar.define.to_a, grammar.required, grammar.locations, grammar.expect, grammar.lex_params, grammar.parse_params]
    grammar.prepare
    graphs = %w[lalr ielr].map do |algorithm|
      engine = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
      engine.compute
      engine.compute_ielr if algorithm == 'ielr'
      [algorithm, engine.states.map { |state| [state.id, state.kernels.map { |item| [item.rule.id, item.position] }, state.transitions.map { |edge| [edge.next_sym.number, edge.to_state.id] }, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number)] }, state.default_reduction_rule&.id] }]
    end
    ['ok', nodes, effects, grammar.rules.map { |rule| [rule.id, rule.lhs.name, rule.rhs.map(&:name), rule.nullable] }, graphs]
  rescue => error
    exceptions << [entry.fetch('name'), error.class.name, error.message]
    ['error', error.message]
  end
  raise result.inspect if (entry.fetch('name').start_with?('accepted') || %w[define-empty nested-param].include?(entry.fetch('name'))) && result[0] != 'ok'
  [entry.fetch('name'), result]
end
if ARGV.include?('--exceptions')
  exceptions.each { |row| puts JSON.generate(row) }
  exit
end
if ARGV.include?('--receipt')
  raise 'Source exception boundary changed' unless exceptions.map { |row| JSON.generate(row) } == File.readlines('spec/fixtures/declaration_syntax/source-exceptions.jsonl', chomp: true)
  expected = File.readlines('spec/fixtures/declaration_syntax/oracle.jsonl', chomp: true)
  raise 'Source declaration syntax changed' unless observations.map { |row| JSON.generate(row) } == expected
  puts JSON.generate(version: 1, tests: [{id: 'syntax-source', collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}])
else
  observations.each { |row| puts JSON.generate(row) }
end
