require "json"
require "../../src/lrama"

private def site(value : Lrama::Lexer::Location?)
  value.try { |loc| {loc.first_line, loc.first_column, loc.last_line, loc.last_column} }
end

private def snapshot(value : Lrama::Grammar::Rule)
  {value.id, value._lhs.try(&.name), value.lhs.try(&.name), value.lhs_tag.try(&.s_value),
   value._rhs.try(&.map { |id| {id.name, id.kind.to_s} }), value.rhs.try(&.map { |sym| {sym.number, sym.name, sym.term?} }),
   value.token_code.try(&.s_value), value.position_in_original_rule_rhs, value.nullable, value.precedence_sym.try(&.name),
   value.lineno, site(value._lhs_location), value._rhs_locations.try(&.map { |loc| site(loc) }), value.original_rule.try { |original| {original.id} }}
end

private def graph(engine : Lrama::States)
  engine.states.map do |state|
    {state.id, state.kernels.map { |item| {item.rule.id, item.position} }, state.closure.map { |item| {item.rule.id, item.position} },
     state.transitions.map { |transition| {transition.next_sym.number, transition.to_state.id} }, state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }, state.default_reduction_rule.try(&.id)}
  end
end

private def parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("sparse.y", text))).parse
end

private def context
  parse("%%\nstart:;\n")
end

private def code_rule(entry : JSON::Any)
  Lrama::Grammar::Rule.new(token_code: Lrama::Lexer::Token::UserCode.new(entry["code"].as_s), position_in_original_rule_rhs: entry["position"].as_i?)
end

fixture = JSON.parse(File.read("spec/fixtures/sparse_rules/cases.json"))
observations = [] of String
errors = [] of String
raw_id = Lrama::Grammar::Symbol::Id.new(name: "NUM", kind: :ident)
symbol = Lrama::Grammar::Symbol.new(id: raw_id, term: true)
[nil, [] of Lrama::Grammar::Symbol::Id, [raw_id]].each_with_index do |raw, raw_index|
  [nil, [] of Lrama::Grammar::Symbol, [symbol]].each_with_index do |rhs, resolved_index|
    value = Lrama::Grammar::Rule.new(_rhs: raw, rhs: rhs)
    observations << {"constructor", raw_index, resolved_index, snapshot(value), value._rhs.same?(raw), value.rhs.same?(rhs)}.to_json
  end
end
value = Lrama::Grammar::Rule.new
other = Lrama::Grammar::Rule.new(_rhs: [] of Lrama::Grammar::Symbol::Id, rhs: nil)
observations << {"sparse", snapshot(value), value == other, value == Lrama::Grammar::Rule.new(rhs: [] of Lrama::Grammar::Symbol), value.initial_rule?, value.precedence.try(&.precedence), value.contains_at_reference?, value.translated_code(context)}.to_json
raw, rhs = [raw_id], [symbol]
value._rhs = raw
value.rhs = rhs
observations << {"assigned", snapshot(value), value._rhs.same?(raw), value.rhs.same?(rhs)}.to_json
raw.clear
rhs.clear
observations << {"mutated", snapshot(value), value.empty_rule?}.to_json
replacement = [symbol]
returned = value.rhs = replacement
observations << {"replaced", snapshot(value), value.rhs.same?(replacement), returned.same?(replacement), rhs.empty?}.to_json
value._rhs = nil
returned = value.rhs = nil
observations << {"reset", snapshot(value), returned.nil?, value == Lrama::Grammar::Rule.new}.to_json
fixture["actions"].as_a.each_with_index do |entry, index|
  [false, true].each do |original|
    value = code_rule(entry)
    value.original_rule = Lrama::Grammar::Rule.new if original
    observations << {"action", index, original, value.translated_code(context), value.contains_at_reference?, snapshot(value)}.to_json
  end
end
[false, true].each do |resolved|
  ["empty_rule?", "display_name", "display_name_without_action", "as_comment", "with_actions", "to_diagrams"].each do |method|
    value = Lrama::Grammar::Rule.new(lhs: resolved ? symbol : nil)
    begin
      case method
      when "empty_rule?"                 then value.empty_rule?
      when "display_name"                then value.display_name
      when "display_name_without_action" then value.display_name_without_action
      when "as_comment"                  then value.as_comment
      when "with_actions"                then value.with_actions
      when "to_diagrams"                 then value.to_diagrams
      end
    rescue error
      errors << {"query", resolved, method, error.class.name, error.message, snapshot(value)}.to_json
      next
    end
    raise "Expected sparse query to reject missing RHS"
  end
end
fixture["invalid_actions"].as_a.each_with_index do |entry, index|
  value = code_rule(entry)
  begin
    value.translated_code(context)
  rescue error
    errors << {"action", index, error.class.name, error.message, snapshot(value)}.to_json
    next
  end
  raise "Expected sparse action to reject missing context"
end
fixture["grammars"].as_a.each do |entry|
  grammar = parse(entry["grammar"].as_s)
  grammar.resolve_inline_rules
  grammar.normalize_rules
  observations << {"normalized", entry["name"].as_s, grammar.rules.map { |rule| snapshot(rule) }}.to_json
  grammar.collect_symbols
  grammar.set_lhs_and_rhs
  observations << {"resolved", entry["name"].as_s, grammar.rules.map { |rule| snapshot(rule) }}.to_json
  grammar = parse(entry["grammar"].as_s)
  grammar.prepare
  grammar.validate!
  observations << {"prepared", entry["name"].as_s, grammar.rules.map { |rule| snapshot(rule) }}.to_json
  ["lalr", "ielr"].each do |algorithm|
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", entry["name"].as_s, algorithm, graph(engine)}.to_json
  end
end
if ARGV.includes?("--boundaries")
  puts errors.join('\n')
elsif ARGV.includes?("--receipt")
  raise "Native sparse-rule payload changed" unless observations == File.read_lines("spec/fixtures/sparse_rules/oracle.jsonl")
  raise "Native sparse-rule boundaries changed" unless errors == File.read_lines("spec/fixtures/sparse_rules/native-boundaries.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "sparse-logos" {% else %} "sparse-native" {% end %}
  count = observations.size + errors.size
  puts({version: 1, tests: [{id: check_id, collected: count, executed: count, passed: count, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
