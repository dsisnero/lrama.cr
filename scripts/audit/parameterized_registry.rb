require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(0,'lrama'))

def site(loc)
  loc && [loc.first_line,loc.first_column,loc.last_line,loc.last_column]
end

def token(value)
  value && [value.class.name.split('::').last,value.s_value,site(value.location)]
end

def action(value)
  value && [token(value.code),value.alias_name,token(value.tag),site(value.location)]
end

def node(value)
  case value
  when Lrama::Grammar::Node::RuleRhs::Symbol
    ['Symbol',token(value.token),value.alias_name,site(value.location)]
  when Lrama::Grammar::Node::RuleRhs::InstantiateRule
    ['InstantiateRule',value.name,value.args.map { |arg| node(arg) },value.alias_name,token(value.lhs_tag),site(value.location)]
  else raise "Unsupported node #{value.class}"
  end
end

def rhs(value)
  [value.symbols.map { |entry| node(entry) },action(value.action),value.precedence_sym&.id&.name]
end

def rule(value)
  [value.name,value.parameters.map { |entry| token(entry) },value.required_parameters_count,token(value.tag),value.inline?,value.to_s,value.rhs.map { |entry| rhs(entry) }]
end

def parse(text)
  Lrama::Parser.new(text,'parameter.y').parse
end

def lowered(grammar)
  grammar.rules.map do |value|
    code = value.token_code
    refs = code && code.references.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,ref.ex_tag&.s_value,ref.first_column,ref.last_column] }
    [value._lhs.name,value._rhs.map { |id| [id.name,id.kind.to_s] },site(value._lhs_location),value._rhs_locations&.map { |loc| site(loc) },value.lineno,token(value.lhs_tag),token(code),refs,value.precedence_sym&.id&.name]
  end
end

if ARGV.include?('--outcomes')
  JSON.parse(File.read('spec/fixtures/parameterized_registry/cases.json')).each do |entry|
    grammar = parse(entry.fetch('target'))
    supplied = parse(entry.fetch('donor')).parameterized_rules
    case entry.fetch('mode')
    when 'replace' then grammar.parameterized_resolver.rules = supplied
    when 'append' then grammar.add_parameterized_rule(supplied.first)
    when 'prepend' then grammar.prepend_parameterized_rules(supplied)
    when 'clear' then grammar.parameterized_resolver.rules = []
    else raise 'Unknown mode'
    end
    outcome = begin grammar.prepare; ['ok',lowered(grammar)]; rescue => error; raise if error.is_a?(NoMethodError); ['error',error.message]; end
    puts [entry.fetch('name'),outcome].to_json
  end
  grammar = parse("%token A\n%rule wrap(X): X { old(); };\n%%\nstart: wrap(A);\n")
  grammar.prepare
  puts ['after-prepare/before',['ok',lowered(grammar)]].to_json
  grammar.parameterized_resolver.rules = parse("%token A\n%rule wrap(X): X { new(); };\n%%\nstart: A;\n").parameterized_rules
  grammar.prepend_parameterized_rules([])
  puts ['after-prepare/after',['ok',lowered(grammar)]].to_json
  exit
end

observations = []
seed = parse("%token A\n%rule one(X): X;\n%rule %inline two(X): X;\n%%\nseed: A;\n").parameterized_rules
first, second = seed
signature = ->(values) { values.map { |entry| rule(entry) } }
grammar = parse("%token A\n%%\nstart: A;\n")
original = grammar.parameterized_rules
cache = grammar.parameterized_resolver.created_lhs_list
cached_id = Lrama::Grammar::Symbol::Id.new(name:'saved',kind: :ident)
cache << cached_id
observations << ['empty',signature.call(original),original.equal?(grammar.parameterized_resolver.rules)].to_json
replacement = []
grammar.parameterized_resolver.rules = replacement
observations << ['replace-empty',signature.call(grammar.parameterized_rules),grammar.parameterized_rules.equal?(replacement),original.equal?(replacement),original.empty?].to_json
replacement = [first]
grammar.parameterized_resolver.rules = replacement
observations << ['replace',signature.call(grammar.parameterized_rules),grammar.parameterized_rules.equal?(replacement),grammar.parameterized_rules.first.equal?(first)].to_json
result = grammar.add_parameterized_rule(second)
observations << ['root-append',signature.call(result),result.equal?(replacement),grammar.parameterized_rules.equal?(result)].to_json
result = grammar.parameterized_resolver.add_rule(first)
observations << ['resolver-append',signature.call(grammar.parameterized_rules),result.equal?(grammar.parameterized_rules)].to_json
result = grammar.parameterized_rules << second
observations << ['view-append',signature.call(grammar.parameterized_resolver.rules),result.equal?(grammar.parameterized_resolver.rules)].to_json
old = grammar.parameterized_rules
prefix = [first]
result = grammar.prepend_parameterized_rules(prefix)
observations << ['prepend',signature.call(result),signature.call(old),signature.call(prefix),result.equal?(grammar.parameterized_rules),result.equal?(grammar.parameterized_resolver.rules),result.equal?(old),result.equal?(prefix),result.first.equal?(first)].to_json
old = grammar.parameterized_rules
result = grammar.prepend_parameterized_rules([])
observations << ['empty-prepend',signature.call(result),result.equal?(old),result.equal?(grammar.parameterized_rules),result.equal?(grammar.parameterized_resolver.rules)].to_json
old = grammar.parameterized_rules
result = grammar.prepend_parameterized_rules(old)
observations << ['alias-prepend',signature.call(result),signature.call(old),result.equal?(old),result.equal?(grammar.parameterized_resolver.rules),result[0].equal?(result[old.size])].to_json
grammar.parameterized_rules.clear
observations << ['view-clear',signature.call(grammar.parameterized_resolver.rules),grammar.parameterized_rules.equal?(result)].to_json
observations << ['cache',cache.map { |id| [id.name,id.kind.to_s] },cache.equal?(grammar.parameterized_resolver.created_lhs_list),cache.first.equal?(cached_id)].to_json
class RegistryAuditOverride < Lrama::Grammar
  def parameterized_resolver
    @public_view ||= Lrama::Grammar::Parameterized::Resolver.new
  end
  def stored_resolver
    @parameterized_resolver
  end
end
custom = RegistryAuditOverride.new(Lrama::Grammar::Counter.new(0),Lrama::Grammar::Counter.new(0),false)
added = custom.add_parameterized_rule(first)
result = custom.prepend_parameterized_rules([second])
observations << ['overridden-reader',signature.call(custom.parameterized_rules),signature.call(custom.parameterized_resolver.rules),custom.parameterized_rules.equal?(custom.stored_resolver.rules),result.equal?(custom.stored_resolver.rules),added.equal?(result)].to_json
JSON.parse(File.read('spec/fixtures/parameterized_registry/cases.json')).each do |entry|
  grammar = parse(entry.fetch('target'))
  supplied = parse(entry.fetch('donor')).parameterized_rules
  before = signature.call(grammar.parameterized_rules)
  donor_before = signature.call(supplied)
  old = grammar.parameterized_rules
  result = case entry.fetch('mode')
  when 'replace' then (grammar.parameterized_resolver.rules = supplied)
  when 'append' then grammar.add_parameterized_rule(supplied.first)
  when 'prepend' then grammar.prepend_parameterized_rules(supplied)
  when 'clear' then (grammar.parameterized_resolver.rules = [])
  else raise 'Unknown mode'
  end
  edited = signature.call(grammar.parameterized_rules)
  cache = grammar.parameterized_resolver.created_lhs_list
  outcome = begin grammar.prepare; ['ok',lowered(grammar)]; rescue => error; raise if error.is_a?(NoMethodError); ['error',error.message]; end
  observations << ['prepared',entry.fetch('name'),before,edited,signature.call(grammar.parameterized_rules),donor_before,signature.call(supplied),grammar.parameterized_rules.equal?(grammar.parameterized_resolver.rules),result.equal?(grammar.parameterized_rules),old.equal?(result),cache.equal?(grammar.parameterized_resolver.created_lhs_list),cache.map { |id| [id.name,id.kind.to_s] },outcome].to_json
end
grammar = parse("%token A\n%rule wrap(X): X { old(); };\n%%\nstart: wrap(A);\n")
grammar.prepare
before = lowered(grammar)
cache = grammar.parameterized_resolver.created_lhs_list
stamps = cache.map(&:object_id)
replacement = parse("%token A\n%rule wrap(X): X { new(); };\n%%\nstart: A;\n").parameterized_rules
grammar.parameterized_resolver.rules = replacement
grammar.prepend_parameterized_rules([])
observations << ['after-prepare',signature.call(grammar.parameterized_rules),before,lowered(grammar),cache.map { |id| [id.name,id.kind.to_s] },cache.equal?(grammar.parameterized_resolver.created_lhs_list),stamps == cache.map(&:object_id)].to_json
if ARGV.include?('--receipt')
  abort 'Source registry contracts changed' unless observations == File.readlines('spec/fixtures/parameterized_registry/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'registry-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
