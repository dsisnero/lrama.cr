require 'json'
require 'stringio'
require File.expand_path('lib/lrama',ARGV.fetch(0,'lrama'))

def parse(text,locations=false)
  Lrama::Parser.new(text,'flags.y',false,locations).parse
end

def flags(grammar)
  [grammar.locations,grammar.required,grammar.no_stdlib]
end

def required_warning(grammar,enabled)
  io = StringIO.new
  Lrama::Warnings::Required.new(Lrama::Logger.new(io),enabled).warn(grammar)
  io.string
end

def refs(grammar)
  grammar.rules.map { |rule| [rule._lhs.name,rule.contains_at_reference?,rule.token_code&.references&.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,ref.ex_tag&.s_value,ref.first_column,ref.last_column] }] }
end

def merge_library(grammar)
  command = Lrama::Command.allocate
  command.instance_variable_set(:@options,Struct.new(:debug,:locations,:define).new(false,false,{}))
  command.send(:merge_stdlib,grammar)
end

observations = []
[false,true].repeated_permutation(3).each do |locations,required,no_stdlib|
  grammar = parse("%%\nstart: %empty;\n")
  result = [(grammar.locations = locations),(grammar.required = required),(grammar.no_stdlib = no_stdlib)]
  observations << ['assign',result,flags(grammar),required_warning(grammar,false),required_warning(grammar,true)].to_json
end
JSON.parse(File.read('spec/fixtures/feature_flags/cases.json')).each do |entry|
  grammar = parse(entry.fetch('source'),entry.fetch('locations'))
  before = flags(grammar)
  if values = entry['override']
    grammar.locations,grammar.required,grammar.no_stdlib = values
  end
  edited = flags(grammar)
  grammar.prepare
  prepared = flags(grammar)
  rule_refs = refs(grammar)
  grammar.locations = false
  inferred = grammar.send(:set_locations)
  observations << ['prepared',entry.fetch('name'),before,edited,prepared,rule_refs,inferred,flags(grammar),required_warning(grammar,true)].to_json
end
[false,true].each do |no_stdlib|
  grammar = parse("%token A\n%%\nstart: option(A);\n")
  grammar.no_stdlib = no_stdlib
  merge_library(grammar)
  library = grammar.parameterized_rules.map { |rule| [rule.name,rule.required_parameters_count,rule.inline?] }
  outcome = begin grammar.prepare; ['ok',grammar.rules.map { |rule| [rule._lhs.name,rule._rhs.map(&:name)] }]; rescue => error; ['error',error.message]; end
  observations << ['library',no_stdlib,flags(grammar),library,outcome].to_json
end
class FlagAuditOverride < Lrama::Grammar
  def locations?; true; end
  def required?; true; end
  def no_stdlib?; true; end
end
custom = FlagAuditOverride.new(Lrama::Grammar::Counter.new(0),Lrama::Grammar::Counter.new(0),false)
warning = required_warning(custom,true)
merge_library(custom)
observations << ['predicate-overrides',flags(custom),warning,custom.parameterized_rules.map { |rule| [rule.name,rule.required_parameters_count,rule.inline?] }].to_json
if ARGV.include?('--receipt')
  abort 'Source feature flags changed' unless observations == File.readlines('spec/fixtures/feature_flags/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'flags-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
