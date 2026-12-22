require "json"
require "../../src/lrama"

private def site(loc : Lrama::Lexer::Location?)
  loc.try { |value| {value.first_line, value.first_column, value.last_line, value.last_column} }
end

private def token(value : Lrama::Lexer::Token::Base?)
  value.try { |entry| {entry.class.name.split("::").last, entry.s_value, site(entry.location)} }
end

private def action(value : Lrama::Grammar::Node::RuleRhs::Action?)
  value.try { |entry| {token(entry.code), entry.alias_name, token(entry.tag), site(entry.location)} }
end

private def node(value : Lrama::Grammar::Node::RuleRhs::Rhs) : JSON::Any
  case value
  when Lrama::Grammar::Node::RuleRhs::Symbol
    JSON.parse({"Symbol", token(value.token), value.alias_name, site(value.location)}.to_json)
  when Lrama::Grammar::Node::RuleRhs::InstantiateRule
    JSON.parse({"InstantiateRule", value.name, value.args.map { |arg| node(arg) }, value.alias_name, token(value.lhs_tag), site(value.location)}.to_json)
  when Lrama::Grammar::Node::RuleRhs::Action
    JSON.parse({"Action", action(value)}.to_json)
  when Lrama::Grammar::Node::RuleRhs::Empty
    JSON.parse({"Empty", site(value.location)}.to_json)
  else
    raise "Unsupported node #{value.class}"
  end
end

private def rule(value : Lrama::Grammar::Rule)
  lhs = value.lhs || raise "Missing LHS"
  {value.id, value._lhs.try(&.name), site(value._lhs_location), value._rhs!.map { |id| {id.name, id.kind.to_s} }, value._rhs_locations.try(&.map { |loc| site(loc) }),
   lhs.number, lhs.name, value.rhs!.map { |sym| {sym.number, sym.name} }, token(value.lhs_tag), token(value.token_code),
   value.position_in_original_rule_rhs, value.nullable, value.precedence_sym.try(&.number), value.lineno, value.original_rule.try(&.id)}
end

private def graph(engine : Lrama::States)
  engine.states.map do |state|
    {state.id, state.kernels.map { |item| {item.rule.id, item.position} }, state.closure.map { |item| {item.rule.id, item.position} },
     state.transitions.map { |transition| {transition.next_sym.number, transition.to_state.id} }, state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }, state.default_reduction_rule.try(&.id)}
  end
end

private def builder_snapshot(value : Lrama::Grammar::RuleBuilder)
  {value.lhs.try(&.name), site(value.lhs_location), value.lhs_alias_name, value.line, token(value.lhs_tag), value.rhs.map { |entry| node(entry) }, action(value.action), value.precedence_sym.try(&.id.name)}
end

private def signature(values : Array(Lrama::Grammar::RuleBuilder))
  values.map { |value| builder_snapshot(value) }
end

private class SpecializedEmpty < Lrama::Lexer::Token::Empty
end

private def parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("empty.y", text))).parse
end

if ARGV.includes?("--boundaries")
  value = Lrama::Lexer::Token::Empty.new
  error = begin
    value.first_line
    nil
  rescue ex
    {ex.class.name, ex.message}
  end
  puts({"coordinates", error, site(value.location)}.to_json)
  grammar = parse("%token A\n%%\nstart: A;\n")
  original = grammar.rule_builders.first
  builder = grammar.create_rule_builder(original.rule_counter, original.midrule_action_counter)
  error = begin
    builder.add_rhs(value)
    nil
  rescue ex
    {ex.class.name, ex.message}
  end
  puts({"adapter", error, site(value.location), builder.rhs.empty?, builder.line}.to_json)
  exit
end

observations = [] of String
file = Lrama::Lexer::GrammarFile.new("token.y", "head\n  %empty\n")
location = Lrama::Lexer::Location.new(file, 2, 2, 2, 8)
other = Lrama::Lexer::Location.new(file, 1, 0, 1, 4)
["omitted", "nil", "located", "other"].each do |mode|
  value = case mode
          when "omitted" then Lrama::Lexer::Token::Empty.new
          when "nil"     then Lrama::Lexer::Token::Empty.new(location: nil)
          when "located" then Lrama::Lexer::Token::Empty.new(location)
          else                Lrama::Lexer::Token::Empty.new(other)
          end
  coordinates = value.location.try { {value.first_line, value.first_column, value.last_line, value.last_column, value.line, value.column} }
  observations << {"constructor", mode, token(value), value.to_s, value.loc.same?(value.location), coordinates, value == Lrama::Lexer::Token::Empty.new, value == Lrama::Lexer::Token::Ident.new("%empty")}.to_json
end
special = SpecializedEmpty.new
observations << {"class-guard", special == SpecializedEmpty.new, special == Lrama::Lexer::Token::Empty.new, Lrama::Lexer::Token::Empty.new == special, special.s_value, site(special.location)}.to_json
grammar = parse("%token A\n%%\nstart: A;\n")
original = grammar.rule_builders.first
builder = grammar.create_rule_builder(original.rule_counter, original.midrule_action_counter)
value = Lrama::Lexer::Token::Empty.new(location)
node_value = Lrama::Grammar::Node::RuleRhs.from_token(value)
result = builder.add_rhs(node_value)
observations << {"located-adapter", token(value), node(node_value), node_value.location.same?(value.location), result, builder_snapshot(builder)}.to_json
JSON.parse(File.read("spec/fixtures/empty_tokens/errors.json")).as_a.each do |text|
  error = begin
    parse(text.as_s)
    nil
  rescue ex
    ex.message
  end
  observations << {"invalid-empty", text.as_s, error}.to_json
end
JSON.parse(File.read("spec/fixtures/empty_tokens/cases.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |algorithm|
    grammar = parse(entry["grammar"].as_s)
    grammar.define["lr.type"] = algorithm
    before = signature(grammar.rule_builders)
    adapter = nil
    if entry["name"].as_s == "factory"
      original = grammar.rule_builders.first
      value = Lrama::Lexer::Token::Empty.new(original.rhs.first.location)
      builder = grammar.create_rule_builder(original.rule_counter, original.midrule_action_counter)
      builder.lhs = original.lhs
      builder.lhs_location = original.lhs_location
      node_value = Lrama::Grammar::Node::RuleRhs.from_token(value)
      builder.add_rhs(node_value)
      builder.complete_input
      grammar.rule_builders = [builder]
      adapter = {token(value), node_value.location.same?(value.location)}
    end
    edited = signature(grammar.rule_builders)
    grammar.prepare
    sets = grammar.symbols.map do |sym|
      bitmap = sym.first_set_bitmap || raise "Missing FIRST bitmap"
      {sym.number, sym.name, sym.nullable, sym.first_set.map(&.number), Lrama::Bitmap.to_array(bitmap)}
    end
    observations << {"prepared", entry["name"].as_s, algorithm, before, edited, signature(grammar.rule_builders), adapter, grammar.rules.map { |entry_rule| rule(entry_rule) }, sets, grammar.sym_to_rules.map { |number, bucket| {number, bucket.map(&.id)} }}.to_json
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", entry["name"].as_s, algorithm, graph(engine)}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native Empty contracts changed" unless observations == File.read_lines("spec/fixtures/empty_tokens/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "empty-logos" {% else %} "empty-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
