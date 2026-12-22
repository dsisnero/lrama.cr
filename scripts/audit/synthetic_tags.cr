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
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("synthetic.y", text))).parse
end

private def refs(code : Lrama::Lexer::Token::UserCode)
  code.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, token(ref.ex_tag), ref.first_column, ref.last_column} }
end

observations = [] of String
file = Lrama::Lexer::GrammarFile.new("tag.y", "<value>")
location = Lrama::Lexer::Location.new(file, 1, 0, 1, 7)
["<value>", "<member.path>", "<>", "<é中>"].each do |text|
  ["omitted", "nil", "located"].each do |mode|
    value = case mode
            when "omitted" then Lrama::Lexer::Token::Tag.new(text)
            when "nil"     then Lrama::Lexer::Token::Tag.new(text, nil)
            else                Lrama::Lexer::Token::Tag.new(text, location)
            end
    located = Lrama::Lexer::Token::Tag.new(text, location)
    observations << {"tag", text, mode, token(value), value.loc.same?(value.location), value.member, value.to_s, value == located, located == value}.to_json
  end
end
["$<value>$ = $<value>1;", "$<é中>out = $<é中>[item];", "$<value>1 + @1 + $:1;", "\"$<ignored>1\"; /* $<ignored>2 */ $<value>$;"].each do |text|
  [false, true].each do |located|
    code = Lrama::Lexer::Token::UserCode.new(text, located ? location : nil)
    values = code.references
    observations << {"references", text, located, token(code), refs(code), values.same?(code.references), values.map_with_index { |ref, index| ref.ex_tag.try(&.same?(code.references[index].ex_tag)) }}.to_json
  end
end
["emit($$);", "site(@$);"].each do |text|
  [false, true].each do |located|
    code = Lrama::Lexer::Token::UserCode.new(text, located ? location : nil)
    tag = Lrama::Lexer::Token::Tag.new("<value>")
    wrapper = Lrama::Grammar::Code::PrinterCode.new(:printer, code, tag)
    observations << {"printer", text, located, token(tag), token(code), wrapper.translated_code, refs(code)}.to_json
  end
end
error_file = Lrama::Lexer::GrammarFile.new("error.y", "$<value>1")
error_location = Lrama::Lexer::Location.new(error_file, 1, 0, 1, 9)
code = Lrama::Lexer::Token::UserCode.new("$<value>1", error_location)
error = begin
  code.invalid_ref(code.references.first, "invalid reference")
  nil
rescue ex
  ex.message
end
observations << {"located-error", error}.to_json
JSON.parse(File.read("spec/fixtures/synthetic_tags/cases.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |algorithm|
    grammar = parse(entry["grammar"].as_s)
    grammar.define["lr.type"] = algorithm
    grammar.prepare
    observations << {"prepared", entry["name"].as_s, algorithm, grammar.rules.map { |value| rule(value) }, grammar.rules.map { |value| value.token_code.try { |token_code| refs(token_code) } }, grammar.symbols.map { |sym| {sym.number, sym.name, token(sym.tag)} }}.to_json
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", entry["name"].as_s, algorithm, graph(engine)}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native synthetic tag contracts changed" unless observations == File.read_lines("spec/fixtures/synthetic_tags/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "tags-logos" {% else %} "tags-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
