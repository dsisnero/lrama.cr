require "json"
require "../../src/lrama"

private def graph(engine : Lrama::States)
  engine.states.map do |state|
    {state.id, state.kernels.map { |item| {item.rule.id, item.position} }, state.closure.map { |item| {item.rule.id, item.position} },
     state.transitions.map { |transition| {transition.next_sym.number, transition.to_state.id} }, state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }, state.default_reduction_rule.try(&.id)}
  end
end

observations = [] of String
JSON.parse(File.read("spec/fixtures/semantic_values/execution.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |algorithm|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("semantic.y", entry["native"].as_s))).parse
    grammar.prepare
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {entry["name"].as_s, algorithm, graph(engine)}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native semantic state graphs changed" unless observations == File.read_lines("spec/fixtures/semantic_values/states.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "semantic-logos" {% else %} "semantic-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
