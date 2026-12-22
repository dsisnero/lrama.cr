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

private def registry_signature(values : Array(Lrama::Grammar::Parameterized::Rule))
  values.map { |entry| rule_snapshot(entry) }
end

observations = [] of String
seed = parse("%token A\n%rule one(X): X;\n%rule %inline two(X): X;\n%%\nseed: A;\n").parameterized_rules
first, second = seed[0], seed[1]
grammar = parse("%token A\n%%\nstart: A;\n")
original = grammar.parameterized_rules
cache = grammar.parameterized_resolver.created_lhs_list
cached_id = Lrama::Grammar::Symbol::Id.new(name: "saved", kind: :ident)
cache << cached_id
observations << {"empty", registry_signature(original), original.same?(grammar.parameterized_resolver.rules)}.to_json
replacement = [] of Lrama::Grammar::Parameterized::Rule
grammar.parameterized_resolver.rules = replacement
observations << {"replace-empty", registry_signature(grammar.parameterized_rules), grammar.parameterized_rules.same?(replacement), original.same?(replacement), original.empty?}.to_json
replacement = [first]
grammar.parameterized_resolver.rules = replacement
observations << {"replace", registry_signature(grammar.parameterized_rules), grammar.parameterized_rules.same?(replacement), grammar.parameterized_rules.first.same?(first)}.to_json
result = grammar.add_parameterized_rule(second)
observations << {"root-append", registry_signature(result), result.same?(replacement), grammar.parameterized_rules.same?(result)}.to_json
result = grammar.parameterized_resolver.add_rule(first)
observations << {"resolver-append", registry_signature(grammar.parameterized_rules), result.same?(grammar.parameterized_rules)}.to_json
result = grammar.parameterized_rules << second
observations << {"view-append", registry_signature(grammar.parameterized_resolver.rules), result.same?(grammar.parameterized_resolver.rules)}.to_json
old = grammar.parameterized_rules
prefix = [first]
result = grammar.prepend_parameterized_rules(prefix)
observations << {"prepend", registry_signature(result), registry_signature(old), registry_signature(prefix), result.same?(grammar.parameterized_rules), result.same?(grammar.parameterized_resolver.rules), result.same?(old), result.same?(prefix), result.first.same?(first)}.to_json
old = grammar.parameterized_rules
result = grammar.prepend_parameterized_rules([] of Lrama::Grammar::Parameterized::Rule)
observations << {"empty-prepend", registry_signature(result), result.same?(old), result.same?(grammar.parameterized_rules), result.same?(grammar.parameterized_resolver.rules)}.to_json
old = grammar.parameterized_rules
result = grammar.prepend_parameterized_rules(old)
observations << {"alias-prepend", registry_signature(result), registry_signature(old), result.same?(old), result.same?(grammar.parameterized_resolver.rules), result[0].same?(result[old.size])}.to_json
grammar.parameterized_rules.clear
observations << {"view-clear", registry_signature(grammar.parameterized_resolver.rules), grammar.parameterized_rules.same?(result)}.to_json
observations << {"cache", cache.map { |id| {id.name, id.kind.to_s} }, cache.same?(grammar.parameterized_resolver.created_lhs_list), cache.first.same?(cached_id)}.to_json

private class RegistryAuditOverride < Lrama::Grammar
  @public_view = Lrama::Grammar::Parameterized::Resolver.new

  def parameterized_resolver : Lrama::Grammar::Parameterized::Resolver
    @public_view
  end

  def stored_resolver : Lrama::Grammar::Parameterized::Resolver
    @parameterized_resolver
  end
end

custom = RegistryAuditOverride.new
added = custom.add_parameterized_rule(first)
result = custom.prepend_parameterized_rules([second])
observations << {"overridden-reader", registry_signature(custom.parameterized_rules), registry_signature(custom.parameterized_resolver.rules), custom.parameterized_rules.same?(custom.stored_resolver.rules), result.same?(custom.stored_resolver.rules), added.same?(result)}.to_json
JSON.parse(File.read("spec/fixtures/parameterized_registry/cases.json")).as_a.each do |entry|
  grammar = parse(entry["target"].as_s)
  supplied = parse(entry["donor"].as_s).parameterized_rules
  before = registry_signature(grammar.parameterized_rules)
  donor_before = registry_signature(supplied)
  old = grammar.parameterized_rules
  result = case entry["mode"].as_s
           when "replace" then grammar.parameterized_resolver.rules = supplied
           when "append"  then grammar.add_parameterized_rule(supplied.first)
           when "prepend" then grammar.prepend_parameterized_rules(supplied)
           when "clear"   then grammar.parameterized_resolver.rules = [] of Lrama::Grammar::Parameterized::Rule
           else                raise "Unknown mode"
           end
  edited = registry_signature(grammar.parameterized_rules)
  cache = grammar.parameterized_resolver.created_lhs_list
  outcome = begin
    grammar.prepare
    {"ok", lowered(grammar)}
  rescue error
    {"error", error.message}
  end
  observations << {"prepared", entry["name"].as_s, before, edited, registry_signature(grammar.parameterized_rules), donor_before, registry_signature(supplied), grammar.parameterized_rules.same?(grammar.parameterized_resolver.rules), result.same?(grammar.parameterized_rules), old.same?(result), cache.same?(grammar.parameterized_resolver.created_lhs_list), cache.map { |id| {id.name, id.kind.to_s} }, outcome}.to_json
end
grammar = parse("%token A\n%rule wrap(X): X { old(); };\n%%\nstart: wrap(A);\n")
grammar.prepare
before = lowered(grammar)
cache = grammar.parameterized_resolver.created_lhs_list
stamps = cache.map(&.object_id)
replacement = parse("%token A\n%rule wrap(X): X { new(); };\n%%\nstart: A;\n").parameterized_rules
grammar.parameterized_resolver.rules = replacement
grammar.prepend_parameterized_rules([] of Lrama::Grammar::Parameterized::Rule)
observations << {"after-prepare", registry_signature(grammar.parameterized_rules), before, lowered(grammar), cache.map { |id| {id.name, id.kind.to_s} }, cache.same?(grammar.parameterized_resolver.created_lhs_list), stamps == cache.map(&.object_id)}.to_json
if ARGV.includes?("--receipt")
  raise "Native registry contracts changed" unless observations == File.read_lines("spec/fixtures/parameterized_registry/oracle.jsonl")
  puts({version: 1, tests: [{id: "registry-native", collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
