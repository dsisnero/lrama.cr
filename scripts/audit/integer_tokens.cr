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

private def parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("numeric.y", text))).parse
end

private def declared_token(value : Lrama::Grammar::Node::Token)
  {token(value.id), value.token_id, value.alias_name, token(value.tag), site(value.location)}
end

private def numeric_nodes(grammar : Lrama::Grammar)
  grammar.nodes.compact_map do |value|
    case value
    when Lrama::Grammar::Node::ExpectDecl
      JSON.parse({"ExpectDecl", value.number, site(value.location)}.to_json)
    when Lrama::Grammar::Node::TokenDecl
      JSON.parse({"TokenDecl", value.tokens.map { |entry| declared_token(entry) }, site(value.location)}.to_json)
    when Lrama::Grammar::Node::PrecedenceDecl
      JSON.parse({"PrecedenceDecl", value.type.to_s, value.number, value.tokens.map { |entry| declared_token(entry) }, site(value.location)}.to_json)
    end
  end
end

private def lexical(text : String) : String
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("numeric.y", text))
  values = [] of Tuple(String, Bool, Tuple(String, String | Int32 | BigInt, Tuple(Int32, Int32, Int32, Int32)?)?, String)
  error = begin
    while pair = lexer.next_token
      values << {pair[0].to_s, pair[0].is_a?(Symbol), token(pair[1]), pair[1].to_s}
    end
    nil
  rescue ex
    {ex.class.name, ex.message}
  end
  {"lexer", text, values, error}.to_json
end

if ARGV.includes?("--boundaries")
  puts lexical("-7")
  JSON.parse(File.read("spec/fixtures/integer_tokens/boundaries.json")).as_a.each_with_index do |text, index|
    result = begin
      grammar = parse(text.as_s)
      grammar.prepare
      {"ok", grammar.expect, grammar.terms.map { |sym| {sym.name, sym.token_id} }}
    rescue ex
      {"error", ex.class.name, ex.message}
    end
    puts({"boundary", index, result}.to_json)
  end
  exit
end

observations = [] of String
file = Lrama::Lexer::GrammarFile.new("integer.y", "7")
location = Lrama::Lexer::Location.new(file, 1, 0, 1, 1)
JSON.parse(File.read("spec/fixtures/integer_tokens/values.json")).as_a.each do |text|
  integer = BigInt.new(text.as_s)
  ["omitted", "nil", "located"].each do |mode|
    int = mode == "omitted" ? Lrama::Lexer::Token::Int.new(integer) : Lrama::Lexer::Token::Int.new(integer, mode == "located" ? location : nil)
    observations << {"constructor", text.as_s, mode, token(int), int.s_value.is_a?(String), int.to_s, int.loc.same?(int.location), int == Lrama::Lexer::Token::Int.new(integer), int == Lrama::Lexer::Token::Base.new(text.as_s, location), int.errors}.to_json
  end
end
["0012", "7"].each do |text|
  int = Lrama::Lexer::Token::Int.new(text, location)
  observations << {"string-adapter", token(int), int.s_value.is_a?(String), int.to_s, int == Lrama::Lexer::Token::Int.new(BigInt.new(text, text.starts_with?('0') ? 8 : 10))}.to_json
end
JSON.parse(File.read("spec/fixtures/integer_tokens/lexers.json")).as_a.each do |text|
  observations << lexical(text.as_s) unless text.as_s == "-7"
end
JSON.parse(File.read("spec/fixtures/integer_tokens/errors.json")).as_a.each do |text|
  error = begin
    parse(text.as_s)
    nil
  rescue ex
    ex.message
  end
  observations << {"diagnostic", text.as_s, error}.to_json
end
JSON.parse(File.read("spec/fixtures/integer_tokens/cases.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |algorithm|
    grammar = parse(entry["grammar"].as_s)
    grammar.define["lr.type"] = algorithm
    intake = numeric_nodes(grammar)
    grammar.prepare
    observations << {"prepared", entry["name"].as_s, algorithm, intake, grammar.expect, grammar.rules.map { |entry_rule| rule(entry_rule) }, grammar.symbols.map { |sym| {sym.number, sym.name, sym.token_id, sym.alias_name, token(sym.tag), sym.nullable} }, grammar.precedences.map { |precedence| {precedence.type.to_s, precedence.symbol.try(&.name), precedence.precedence, precedence.lineno} }}.to_json
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", entry["name"].as_s, algorithm, graph(engine)}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native integer-token contracts changed" unless observations == File.read_lines("spec/fixtures/integer_tokens/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "integer-logos" {% else %} "integer-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
