require "json"
require "../../src/lrama"

private def site(loc : Lrama::Lexer::Location?)
  loc.try { |value| {value.first_line, value.first_column, value.last_line, value.last_column} }
end

private def token(value : Lrama::Lexer::Token::Base?)
  value.try { |entry| {entry.class.name.split("::").last, entry.s_value, site(entry.location), entry.referred} }
end

private def action(value : Lrama::Grammar::Node::RuleRhs::Action?)
  value.try { |entry| {token(entry.code), entry.alias_name, token(entry.tag), site(entry.location)} }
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
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("metadata.y", text))).parse
end

private def raw_actions(grammar : Lrama::Grammar)
  grammar.nodes.compact_map do |entry|
    case entry
    when Lrama::Grammar::Node::Rule
      JSON.parse({"rule", entry.id.s_value, entry.rhs.select(Lrama::Grammar::Node::RuleRhs::Action).map { |item| action(item) }}.to_json)
    when Lrama::Grammar::Node::ParameterizedRule
      JSON.parse({"parameterized", entry.name, entry.rhs_list.map { |rhs| rhs.select(Lrama::Grammar::Node::RuleRhs::Action).map { |item| action(item) } }}.to_json)
    end
  end
end

private def references(rule : Lrama::Grammar::Rule)
  rule.token_code.try(&.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, token(ref.ex_tag), ref.first_column, ref.last_column} })
end

private def build(name : String, location : Lrama::Lexer::Location? = nil) : Lrama::Lexer::Token::Base
  case name
  when "Base"     then Lrama::Lexer::Token::Base.new("value", location)
  when "Ident"    then Lrama::Lexer::Token::Ident.new("name", location)
  when "Char"     then Lrama::Lexer::Token::Char.new("'a'", location)
  when "Str"      then Lrama::Lexer::Token::Str.new("\"value\"", location)
  when "Tag"      then Lrama::Lexer::Token::Tag.new("<value>", location)
  when "Empty"    then Lrama::Lexer::Token::Empty.new(location)
  when "Int"      then Lrama::Lexer::Token::Int.new(7, location)
  when "UserCode" then Lrama::Lexer::Token::UserCode.new("$$ = $1;", location)
  else                 raise "Unsupported token #{name}"
  end
end

observations = [] of String
file = Lrama::Lexer::GrammarFile.new("metadata.y", "value")
location = Lrama::Lexer::Location.new(file, 1, 0, 1, 5)
["Base", "Ident", "Char", "Str", "Tag", "Empty", "Int", "UserCode"].each do |name|
  ["omitted", "nil", "located"].each do |mode|
    first = mode == "omitted" ? build(name) : build(name, mode == "located" ? location : nil)
    second = mode == "omitted" ? build(name) : build(name, mode == "located" ? location : nil)
    initial = {token(first), first.to_s, first.errors.dup, first.loc.same?(first.location), first == second}
    mutations = [false, true, nil, false, nil, true].map do |new_value|
      returned = first.referred = new_value
      {new_value, returned, first.referred, first == second, first.to_s, first.errors.dup}
    end
    observations << {"metadata", name, mode, initial, mutations}.to_json
  end
end
JSON.parse(File.read("spec/fixtures/token_reference_metadata/cases.json")).as_a.each do |entry|
  grammar = parse(entry["grammar"].as_s)
  observations << {"parsed", entry["name"].as_s, raw_actions(grammar)}.to_json
  grammar.prepare
  observations << {"prepared", entry["name"].as_s, raw_actions(grammar), grammar.rules.map { |item| {rule(item), references(item)} }}.to_json
  ["lalr", "ielr"].each do |algorithm|
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", entry["name"].as_s, algorithm, graph(engine)}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native metadata contracts changed" unless observations == File.read_lines("spec/fixtures/token_reference_metadata/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "metadata-logos" {% else %} "metadata-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
