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

private def node(value : Lrama::Grammar::Node::RuleRhs::Value) : JSON::Any
  case value
  when Lrama::Grammar::Node::RuleRhs::Symbol
    JSON.parse({"Symbol", token(value.token), value.alias_name, site(value.location)}.to_json)
  when Lrama::Grammar::Node::RuleRhs::InstantiateRule
    JSON.parse({"InstantiateRule", value.name, value.args.map { |arg| node(arg) }, value.alias_name, token(value.lhs_tag), site(value.location)}.to_json)
  else
    raise "Unsupported node #{value.class}"
  end
end

private def rhs(value : Lrama::Grammar::Parameterized::Rhs)
  {value.symbols.map { |entry| node(entry) }, action(value.action), value.precedence_sym.try(&.id.name)}
end

private def rule_snapshot(value : Lrama::Grammar::Parameterized::Rule)
  {value.name, value.parameters.map { |entry| token(entry) }, value.required_parameters_count, token(value.tag), value.inline?, value.to_s, value.rhs.map { |entry| rhs(entry) }}
end

private def parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("parameter.y", text))).parse
end

private def lowered(grammar : Lrama::Grammar)
  grammar.rules.map do |value|
    code = value.token_code
    refs = code.try(&.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value), ref.first_column, ref.last_column} })
    {value._lhs.try(&.name), value._rhs!.map { |id| {id.name, id.kind.to_s} }, site(value._lhs_location), value._rhs_locations.try(&.map { |loc| site(loc) }), value.lineno, token(value.lhs_tag), token(code), refs, value.precedence_sym.try(&.id.name)}
  end
end

observations = [] of String
location = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("manual.y", "X"), 1, 0, 1, 1)
[0, 1, 2].each do |count|
  [false, true].each do |inline|
    [false, true].each do |tagged|
      parameters = Array(Lrama::Lexer::Token::Base).new(count) { |index| Lrama::Lexer::Token::Ident.new("X#{index}", location) }
      list = [Lrama::Grammar::Parameterized::Rhs.new]
      tag = tagged ? Lrama::Lexer::Token::Tag.new("<value>", location) : nil
      value = Lrama::Grammar::Parameterized::Rule.new("wrap", parameters, list, tag: tag, is_inline: inline)
      before = rule_snapshot(value)
      parameters << Lrama::Lexer::Token::Ident.new("Extra", location)
      list << Lrama::Grammar::Parameterized::Rhs.new
      observations << {"constructor", count, inline, tagged, before, rule_snapshot(value), value.parameters.same?(parameters), value.rhs.same?(list), value.tag.same?(tag)}.to_json
    end
  end
end
value = Lrama::Grammar::Parameterized::Rhs.new
observations << {"rhs-default", rhs(value)}.to_json
symbols = [Lrama::Grammar::Node::RuleRhs::Symbol.new(token: Lrama::Lexer::Token::Ident.new("X", location), alias_name: "item", location: location)] of Lrama::Grammar::Node::RuleRhs::Value
raw = Lrama::Lexer::Token::UserCode.new("$$ = $item;", location)
code = Lrama::Grammar::Node::RuleRhs::Action.new(code: raw, alias_name: "result", tag: Lrama::Lexer::Token::Tag.new("<value>", location), location: location)
grammar = parse("%token P\n%%\nstart: P;\n")
precedence = grammar.find_symbol_by_s_value!("P")
value.symbols = symbols
value.action = code
value.precedence_sym = precedence
observations << {"rhs-set", rhs(value), value.symbols.same?(symbols), value.action.same?(code), value.precedence_sym.same?(precedence)}.to_json
value.symbols = [] of Lrama::Grammar::Node::RuleRhs::Value
value.action = nil
value.precedence_sym = nil
observations << {"rhs-clear", rhs(value)}.to_json
JSON.parse(File.read("spec/fixtures/parameterized_contracts/cases.json")).as_a.each do |fixture|
  grammar = parse(fixture["source"].as_s)
  records = grammar.parameterized_rules
  before = records.map { |entry| rule_snapshot(entry) }
  stamps = records.map(&.object_id)
  sharing = records.zip(grammar.nodes.select(Lrama::Grammar::Node::ParameterizedRule)).map do |entry, declaration|
    {entry.parameters.same?(declaration.parameters), entry.tag.same?(declaration.tag), entry.rhs.zip(declaration.rhs_list).map do |part, nodes|
      values = nodes.select { |candidate| candidate.is_a?(Lrama::Grammar::Node::RuleRhs::Symbol) || candidate.is_a?(Lrama::Grammar::Node::RuleRhs::InstantiateRule) }
      {part.symbols.map(&.object_id) == values.map(&.object_id), part.action.same?(nodes.select(Lrama::Grammar::Node::RuleRhs::Action).last?)}
    end}
  end
  result = begin
    grammar.prepare
    {"ok", lowered(grammar)}
  rescue error
    {"error", error.message}
  end
  observations << {"parsed", fixture["name"].as_s, before, records.map { |entry| rule_snapshot(entry) }, stamps == records.map(&.object_id), sharing, result}.to_json
end
if ARGV.includes?("--receipt")
  raise "Native parameterized contracts changed" unless observations == File.read_lines("spec/fixtures/parameterized_contracts/oracle.jsonl")
  puts({version: 1, tests: [{id: "parameterized-native", collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
