require "json"
require "../../src/lrama"

exceptions = [] of Tuple(String, String, String?)
observations = JSON.parse(File.read("spec/fixtures/declaration_syntax/cases.json")).as_a.map do |entry|
  result = begin
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("syntax.y", entry["source"].as_s))).parse
    nodes = grammar.nodes.map do |node|
      location = node.location
      {node.class.name.split("::").last, {location.first_line, location.first_column, location.last_line, location.last_column}}
    end
    effects = {grammar.define.to_a, grammar.required?, grammar.locations?, grammar.expect, grammar.lex_params, grammar.parse_params}
    grammar.prepare
    graphs = ["lalr", "ielr"].map do |algorithm|
      engine = Lrama::States.new(grammar)
      engine.compute
      engine.compute_ielr if algorithm == "ielr"
      {algorithm, engine.states.map do |state|
        {state.id, state.kernels.map { |item| {item.rule.id, item.position} }, state.transitions.map { |edge| {edge.next_sym.number, edge.to_state.id} }, state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }, state.default_reduction_rule.try(&.id)}
      end}
    end
    {"ok", nodes, effects, grammar.rules.map { |rule| {rule.id, (rule.lhs || raise "Missing LHS").name, rule.rhs!.map(&.name), rule.nullable} }, graphs}
  rescue error
    exceptions << {entry["name"].as_s, error.class.name, error.message}
    {"error", error.message}
  end
  {entry["name"].as_s, result}.to_json
end
if ARGV.includes?("--exceptions")
  exceptions.each { |row| puts row.to_json }
  exit
end
if ARGV.includes?("--receipt")
  raise "Native exception boundary changed" unless exceptions.map(&.to_json) == File.read_lines("spec/fixtures/declaration_syntax/native-exceptions.jsonl")
  raise "Native declaration syntax changed" unless observations == File.read_lines("spec/fixtures/declaration_syntax/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "syntax-logos" {% else %} "syntax-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
