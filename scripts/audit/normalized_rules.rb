require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))

class LookupSymbol < Lrama::Grammar::Symbol
  def to_s; 'lookup-symbol'; end
end

def parse
  grammar = Lrama::Parser.new("%token A B\n%%\nstart: item;\nitem: A | B;\n", 'normalized.y').parse
  grammar.prepare
  grammar
end

def site(value)
  value && [value.first_line, value.first_column, value.last_line, value.last_column]
end

def token(value)
  value && [value.class.name.split('::').last, value.s_value, site(value.location)]
end

def rule(value)
  [value.id, value._lhs&.name, site(value._lhs_location), value._rhs.map { |id| [id.name,id.kind.to_s] }, value._rhs_locations&.map { |loc| site(loc) },
   value.lhs.number, value.lhs.name, value.rhs.map { |sym| [sym.number,sym.name] }, token(value.lhs_tag), token(value.token_code),
   value.position_in_original_rule_rhs, value.nullable, value.precedence_sym&.number, value.lineno, value.original_rule&.id]
end

def snapshot(grammar)
  [grammar.rules.map { |entry| rule(entry) }, grammar.sym_to_rules.map { |number,bucket| [number,bucket.map { |entry| rule(entry) }] }]
end

def graph(engine)
  engine.states.map { |state| [state.id, state.kernels.map { |item| [item.rule.id,item.position] }, state.closure.map { |item| [item.rule.id,item.position] },
    state.transitions.map { |transition| [transition.next_sym.number,transition.to_state.id] }, state.reduces.map { |reduce| [reduce.rule.id,reduce.look_ahead&.map(&:number)] }, state.default_reduction_rule&.id] }
end

if ARGV.include?('--boundaries')
  grammar=parse
  bucket=[grammar.rules.last]
  grammar.sym_to_rules=Hash.new(bucket)
  puts ['default-hash',grammar.find_rules_by_symbol(grammar.rules.last.lhs).map(&:id),grammar.sym_to_rules.empty?].to_json
  grammar.rules=[Lrama::Grammar::Rule.new]
  grammar.sym_to_rules={}
  error=begin grammar.send(:fill_sym_to_rules); rescue => e; e.class.name; end
  puts ['unresolved-lhs',error,grammar.sym_to_rules.empty?].to_json
  exit
end

observations=[]
grammar=parse
old=grammar.rules; old_index=grammar.sym_to_rules
replacement=old.reverse
result=(grammar.rules=replacement)
observations << ['replace-rules',snapshot(grammar),result.equal?(replacement),grammar.rules.equal?(replacement),grammar.rules.equal?(old),grammar.sym_to_rules.equal?(old_index),old.map(&:id),grammar.rules.last.equal?(old.first),grammar.unique_rule_s_values,grammar.select_rules_by_s_value('item').map(&:id)].to_json
replacement.clear
observations << ['clear-rules',snapshot(grammar),old.map(&:id)].to_json
grammar=parse
rules=grammar.rules; lhs=rules.last.lhs; number=lhs.number
bucket=[rules.last]; replacement={number=>bucket}; old_index=grammar.sym_to_rules
result=(grammar.sym_to_rules=replacement)
observations << ['replace-index',snapshot(grammar),result.equal?(replacement),grammar.sym_to_rules.equal?(replacement),grammar.rules.equal?(rules),grammar.find_rules_by_symbol!(lhs).equal?(bucket),old_index.map { |key,values| [key,values.map(&:id)] }].to_json
bucket << rules[-2]
observations << ['append-bucket',snapshot(grammar),grammar.find_rules_by_symbol(lhs).equal?(bucket)].to_json
bucket.clear
observations << ['empty-bucket',snapshot(grammar),grammar.find_rules_by_symbol!(lhs).equal?(bucket)].to_json
replacement.delete(number)
missing=LookupSymbol.new(id:Lrama::Grammar::Symbol::Id.new(name:'missing',kind: :ident),term:true)
missing.number=number
error=begin grammar.find_rules_by_symbol!(missing); rescue => e; e.message; end
observations << ['missing',snapshot(grammar),grammar.find_rules_by_symbol(lhs)&.map(&:id),error].to_json
bucket=[rules.last]; replacement[number]=bucket
proxy=Lrama::Grammar::Symbol.new(id:Lrama::Grammar::Symbol::Id.new(name:'proxy',kind: :ident),term:true)
proxy.number=number
observations << ['number-query',grammar.find_rules_by_symbol!(proxy).map(&:id),grammar.find_rules_by_symbol!(proxy).equal?(bucket)].to_json
2.times do |pass|
  result=grammar.send(:fill_sym_to_rules)
  observations << ['fill',pass,snapshot(grammar),result.equal?(rules),grammar.sym_to_rules.equal?(replacement),grammar.find_rules_by_symbol!(lhs).equal?(bucket)].to_json
end
replacement.clear
observations << ['clear-index',snapshot(grammar),grammar.rules.equal?(rules),grammar.unique_rule_s_values,grammar.select_rules_by_s_value('missing').map(&:id)].to_json
['copy','index-only','filtered'].each do |mode|
  ['lalr','ielr'].each do |algorithm|
    grammar=parse
    grammar.define['lr.type']=algorithm
    grammar.rules=grammar.rules.dup
    index=grammar.sym_to_rules.transform_values(&:dup)
    lhs=grammar.rules.last.lhs
    index[lhs.number]=[grammar.rules.last] if mode!='copy'
    grammar.rules=[grammar.rules[0],grammar.rules[1],grammar.rules.last] if mode=='filtered'
    grammar.sym_to_rules=index
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new));engine.compute
    engine.compute_ielr if algorithm=='ielr'
    before=graph(engine)
    held_rules=grammar.rules;held_index=grammar.sym_to_rules
    grammar.rules=[];grammar.sym_to_rules={}
    observations << ['states',mode,algorithm,before,graph(engine)==before,held_rules.map(&:id),held_index.map { |key,values| [key,values.map(&:id)] }].to_json
  end
end
if ARGV.include?('--receipt')
  abort 'Source normalized rules changed' unless observations==File.readlines('spec/fixtures/normalized_rules/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'normalized-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
