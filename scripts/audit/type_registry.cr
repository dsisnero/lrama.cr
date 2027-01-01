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
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("types.y", text))).parse
  grammar.types.map! do |type|
    type.id.name == "spare" ? Lrama::Grammar::Type.new(id: Lrama::Grammar::Symbol::Id.new(name: grammar.types.first.id.name, kind: type.id.kind), tag: type.tag, location: type.location) : type
  end
  grammar
end

private def types(values : Array(Lrama::Grammar::Type))
  values.map { |value| { {value.id.name, value.id.kind.to_s}, token(value.tag) } }
end

private def resolved(grammar : Lrama::Grammar)
  grammar.symbols.map { |sym| {sym.number, sym.name, sym.term?, token(sym.tag)} }
end

private def edit(grammar : Lrama::Grammar, mode : String)
  original = grammar.types
  replacement = original.reverse
  grammar.types = replacement
  case mode
  when "clear"  then replacement.clear
  when "record" then replacement[-1] = Lrama::Grammar::Type.new(id: original.first.id, tag: nil)
  when "accept" then replacement << Lrama::Grammar::Type.new(id: Lrama::Grammar::Symbol::Id.new(name: "$accept", kind: :ident), tag: original.first.tag)
  when "missing", "terminal"
    id = Lrama::Grammar::Symbol::Id.new(name: mode == "missing" ? "unknown" : "A", kind: :ident)
    replacement << Lrama::Grammar::Type.new(id: id, tag: original.first.tag)
  end
  if mode == "append"
    location = grammar.rule_builders.first.lhs_location || raise "Missing location"
    id_token = Lrama::Lexer::Token::Ident.new("start", location)
    grammar.add_type(id_token, nil)
  end
  {original, replacement}
end

observations = [] of String
grammar = parse("%token A\n%type <first> start\n%type <second> spare\n%%\nstart: A;\n")
original = grammar.types
replacement = original.reverse
result = grammar.types = replacement
observations << {"replace", types(original), types(replacement), result.same?(replacement), grammar.types.same?(replacement), replacement.first.same?(original.last)}.to_json
replacement.clear
observations << {"clear", types(original), types(grammar.types), grammar.types.same?(replacement)}.to_json
id_token = Lrama::Lexer::Token::Ident.new("start", grammar.rule_builders.first.lhs_location || raise "Missing location")
result = grammar.types << Lrama::Grammar::Type.new(id: Lrama::Grammar::Symbol::Id.from_token(id_token), tag: original.first.tag)
observations << {"append", types(result), result.same?(replacement), result.first.tag.same?(original.first.tag), result.first.id.same?(original.first.id)}.to_json
replacement[0] = Lrama::Grammar::Type.new(id: original.first.id, tag: nil)
observations << {"replace-record", types(original), types(replacement), replacement.first.id.same?(original.first.id), replacement.first.same?(original.first)}.to_json
grammar.prepare
before_symbols = resolved(grammar)
rules = grammar.rules
index = grammar.sym_to_rules
grammar.types = [] of Lrama::Grammar::Type
observations << {"after-prepare", types(grammar.types), before_symbols, resolved(grammar), grammar.rules.same?(rules), grammar.sym_to_rules.same?(index)}.to_json
JSON.parse(File.read("spec/fixtures/type_registry/cases.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |algorithm|
    grammar = parse(entry["grammar"].as_s)
    grammar.define["lr.type"] = algorithm
    original, replacement = edit(grammar, entry["mode"].as_s)
    before = types(grammar.types)
    if ["missing", "terminal"].includes?(entry["mode"].as_s)
      error = begin
        grammar.prepare
        nil
      rescue ex
        ex.message
      end
      observations << {"error", entry["mode"].as_s, algorithm, before, error, types(grammar.types), resolved(grammar), grammar.rules.map { |value| rule(value) }}.to_json
      next
    end
    grammar.prepare
    references = grammar.rules.map { |value| value.token_code.try(&.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, token(ref.ex_tag), ref.first_column, ref.last_column} }) }
    observations << {"prepared", entry["mode"].as_s, algorithm, before, types(grammar.types), types(original), grammar.types.same?(replacement), grammar.types.map { |value| original.any?(&.same?(value)) }, resolved(grammar), grammar.rules.map { |value| rule(value) }, references, grammar.nterms.map { |sym| {sym.name, grammar.types.any? { |type| !type.tag.nil? && sym.tag.same?(type.tag) }} }}.to_json
    engine = Lrama::States.new(grammar)
    engine.compute
    engine.compute_ielr if algorithm == "ielr"
    observations << {"states", entry["mode"].as_s, algorithm, graph(engine)}.to_json
  end
end
boundaries, observations = observations.partition do |row|
  value = JSON.parse(row)
  value[0].as_s == "prepared" && value[1].as_s == "midrule"
end
if ARGV.includes?("--boundaries")
  puts boundaries.join('\n')
  exit
end
if ARGV.includes?("--receipt")
  raise "Native type registry changed" unless observations == File.read_lines("spec/fixtures/type_registry/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "types-logos" {% else %} "types-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
