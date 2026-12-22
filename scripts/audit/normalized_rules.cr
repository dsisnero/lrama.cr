require "json"
require "../../src/lrama"

private class LookupSymbol < Lrama::Grammar::Symbol
  def to_s(io : IO) : Nil
    io << "lookup-symbol"
  end
end

private def parse
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("normalized.y", "%token A B\n%%\nstart: item;\nitem: A | B;\n"))).parse
  grammar.prepare
  grammar
end

private def site(value : Lrama::Lexer::Location?)
  value.try { |loc| {loc.first_line, loc.first_column, loc.last_line, loc.last_column} }
end

private def token(value : Lrama::Lexer::Token::Base?)
  value.try { |entry| {entry.class.name.split("::").last, entry.s_value, site(entry.location)} }
end

private def rule(value : Lrama::Grammar::Rule)
  lhs = value.lhs || raise "Missing LHS"
  {value.id, value._lhs.try(&.name), site(value._lhs_location), value._rhs!.map { |id| {id.name, id.kind.to_s} }, value._rhs_locations.try(&.map { |loc| site(loc) }),
   lhs.number, lhs.name, value.rhs!.map { |sym| {sym.number, sym.name} }, token(value.lhs_tag), token(value.token_code),
   value.position_in_original_rule_rhs, value.nullable, value.precedence_sym.try(&.number), value.lineno, value.original_rule.try(&.id)}
end

private def snapshot(grammar : Lrama::Grammar)
  {grammar.rules.map { |entry| rule(entry) }, grammar.sym_to_rules.map { |number, bucket| {number, bucket.map { |entry| rule(entry) }} }}
end

private def graph(engine : Lrama::States)
  engine.states.map do |state|
    {state.id, state.kernels.map { |item| {item.rule.id, item.position} }, state.closure.map { |item| {item.rule.id, item.position} },
     state.transitions.map { |transition| {transition.next_sym.number, transition.to_state.id} }, state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }, state.default_reduction_rule.try(&.id)}
  end
end

observations = [] of String
grammar = parse
old = grammar.rules
old_index = grammar.sym_to_rules
replacement = old.reverse
result = grammar.rules = replacement
observations << {"replace-rules", snapshot(grammar), result.same?(replacement), grammar.rules.same?(replacement), grammar.rules.same?(old), grammar.sym_to_rules.same?(old_index), old.map(&.id), grammar.rules.last.same?(old.first), grammar.unique_rule_s_values, grammar.select_rules_by_s_value("item").map(&.id)}.to_json
replacement.clear
observations << {"clear-rules", snapshot(grammar), old.map(&.id)}.to_json
grammar = parse
rules = grammar.rules
lhs = rules.last.lhs || raise "Missing LHS"
number = lhs.number || raise "Missing number"
bucket = [rules.last]
replacement_index = {number => bucket}
old_index = grammar.sym_to_rules
result_index = grammar.sym_to_rules = replacement_index
observations << {"replace-index", snapshot(grammar), result_index.same?(replacement_index), grammar.sym_to_rules.same?(replacement_index), grammar.rules.same?(rules), grammar.find_rules_by_symbol!(lhs).same?(bucket), old_index.map { |key, values| {key, values.map(&.id)} }}.to_json
bucket << rules[-2]
observations << {"append-bucket", snapshot(grammar), grammar.find_rules_by_symbol(lhs).same?(bucket)}.to_json
bucket.clear
observations << {"empty-bucket", snapshot(grammar), grammar.find_rules_by_symbol!(lhs).same?(bucket)}.to_json
replacement_index.delete(number)
missing = LookupSymbol.new(Lrama::Grammar::Symbol::Id.new(name: "missing", kind: :ident), term: true, number: number)
error = begin
  grammar.find_rules_by_symbol!(missing)
  nil
rescue ex
  ex.message
end
observations << {"missing", snapshot(grammar), grammar.find_rules_by_symbol(lhs).try(&.map(&.id)), error}.to_json
bucket = [rules.last]
replacement_index[number] = bucket
proxy = Lrama::Grammar::Symbol.new(Lrama::Grammar::Symbol::Id.new(name: "proxy", kind: :ident), term: true, number: number)
observations << {"number-query", grammar.find_rules_by_symbol!(proxy).map(&.id), grammar.find_rules_by_symbol!(proxy).same?(bucket)}.to_json
2.times do |pass|
  result = grammar.fill_sym_to_rules
  observations << {"fill", pass, snapshot(grammar), result.same?(rules), grammar.sym_to_rules.same?(replacement_index), grammar.find_rules_by_symbol!(lhs).same?(bucket)}.to_json
end
replacement_index.clear
observations << {"clear-index", snapshot(grammar), grammar.rules.same?(rules), grammar.unique_rule_s_values, grammar.select_rules_by_s_value("missing").map(&.id)}.to_json
["copy", "index-only", "filtered"].each do |mode|
  ["lalr", "ielr"].each do |algorithm|
    grammar = parse
    grammar.define["lr.type"] = algorithm
    grammar.rules = grammar.rules.dup
    index = grammar.sym_to_rules.transform_values(&.dup)
    lhs = grammar.rules.last.lhs || raise "Missing LHS"
    number = lhs.number || raise "Missing number"
    index[number] = [grammar.rules.last] if mode != "copy"
    grammar.rules = [grammar.rules[0], grammar.rules[1], grammar.rules.last] if mode == "filtered"
    grammar.sym_to_rules = index
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    before = graph(engine)
    held_rules = grammar.rules
    held_index = grammar.sym_to_rules
    grammar.rules = [] of Lrama::Grammar::Rule
    grammar.sym_to_rules = {} of Int32 => Array(Lrama::Grammar::Rule)
    observations << {"states", mode, algorithm, before, graph(engine) == before, held_rules.map(&.id), held_index.map { |key, values| {key, values.map(&.id)} }}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native normalized rules changed" unless observations == File.read_lines("spec/fixtures/normalized_rules/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "normalized-logos" {% else %} "normalized-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
