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
  when Lrama::Grammar::Node::RuleRhs::Action
    ['Action',action(value)]
  when Lrama::Grammar::Node::RuleRhs::Empty
    ['Empty',site(value.location)]
  else raise "Unsupported node #{value.class}"
  end
end

def rule(value)
  [value.id, value._lhs&.name, site(value._lhs_location), value._rhs.map { |id| [id.name,id.kind.to_s] }, value._rhs_locations&.map { |loc| site(loc) },
   value.lhs.number, value.lhs.name, value.rhs.map { |sym| [sym.number,sym.name] }, token(value.lhs_tag), token(value.token_code),
   value.position_in_original_rule_rhs, value.nullable, value.precedence_sym&.number, value.lineno, value.original_rule&.id]
end

def graph(engine)
  engine.states.map { |state| [state.id, state.kernels.map { |item| [item.rule.id,item.position] }, state.closure.map { |item| [item.rule.id,item.position] },
    state.transitions.map { |transition| [transition.next_sym.number,transition.to_state.id] }, state.reduces.map { |reduce| [reduce.rule.id,reduce.look_ahead&.map(&:number)] }, state.default_reduction_rule&.id] }
end

def parse(text)
  Lrama::Parser.new(text,'builders.y').parse
end

def builder(value)
  [value.lhs&.name,site(value.lhs_location),value.lhs_alias_name,value.line,token(value.lhs_tag),value.rhs.map { |entry| node(entry) },action(value.action),value.precedence_sym&.id&.name]
end

def signature(values)
  values.map { |value| builder(value) }
end

def edit(grammar,mode)
  original=grammar.rule_builders
  replacement=case mode
  when 'reverse','explicit-start' then original.reverse
  when 'select' then [original.last]
  when 'empty' then []
  else [original.first]
  end
  grammar.rule_builders=replacement
  if mode=='factory'
    donor=original.last
    created=grammar.create_rule_builder(grammar.rule_builders.first.rule_counter,grammar.rule_builders.first.midrule_action_counter)
    created.lhs=original.first.lhs
    created.lhs_location=original.first.lhs_location
    created.lhs_alias_name=original.first.lhs_alias_name
    donor.rhs.each { |entry| created.add_rhs(entry) }
    created.add_rhs(donor.action) if donor.action
    created.complete_input
    created.line=42
    created.precedence_sym=grammar.find_symbol_by_s_value!('B')
    replacement.clear
    grammar.add_rule_builder(created)
  end
  [original,replacement]
end

observations=[]
grammar=parse("%token A B\n%%\nstart: A | B;\n")
original=grammar.rule_builders; replacement=original.reverse
result=(grammar.rule_builders=replacement)
observations << ['replace',signature(original),signature(replacement),result.equal?(replacement),grammar.rule_builders.equal?(replacement),replacement.first.equal?(original.last),grammar.rules.empty?].to_json
replacement.clear
observations << ['clear',signature(original),signature(grammar.rule_builders),grammar.rule_builders.equal?(replacement)].to_json
result=grammar.add_rule_builder(original.last)
observations << ['append',signature(result),result.equal?(replacement),result.first.equal?(original.last)].to_json
created=grammar.create_rule_builder(grammar.rule_builders.first.rule_counter,grammar.rule_builders.first.midrule_action_counter)
observations << ['factory-empty',builder(created),created.rule_counter.equal?(grammar.rule_builders.first.rule_counter),created.midrule_action_counter.equal?(grammar.rule_builders.first.midrule_action_counter),created.parameterized_resolver.equal?(grammar.parameterized_resolver),grammar.rule_builders.size].to_json
prepared=parse("%token A\n%%\nstart: A;\n")
prepared.prepare
held_rules=prepared.rules; held_index=prepared.sym_to_rules
before=held_rules.map { |value| rule(value) }
prepared.rule_builders=[]
observations << ['after-prepare',signature(prepared.rule_builders),prepared.rules.equal?(held_rules),prepared.sym_to_rules.equal?(held_index),before==prepared.rules.map { |value| rule(value) }].to_json
JSON.parse(File.read('spec/fixtures/rule_builders/cases.json')).each do |entry|
  ['lalr','ielr'].each do |algorithm|
    grammar=parse(entry.fetch('grammar')); grammar.define['lr.type']=algorithm
    cache=grammar.parameterized_resolver.created_lhs_list
    original,replacement=edit(grammar,entry.fetch('mode'))
    before=signature(grammar.rule_builders)
    if entry.fetch('mode')=='empty'
      error=begin grammar.prepare; rescue => ex; ex.message; end
      observations << ['empty',algorithm,before,error,grammar.rules.map { |value| rule(value) },grammar.rule_builders.equal?(replacement)].to_json
      next
    end
    grammar.prepare
    references=grammar.rules.map { |value| value.token_code&.references&.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,token(ref.ex_tag),ref.first_column,ref.last_column] } }
    observations << ['prepared',entry.fetch('mode'),algorithm,before,signature(grammar.rule_builders),signature(original),grammar.rule_builders.equal?(replacement),grammar.rule_builders.map { |value| replacement.any? { |old| old.equal?(value) } },grammar.rules.map { |value| rule(value) },references,grammar.sym_to_rules.map { |number,bucket| [number,bucket.map(&:id)] },cache.equal?(grammar.parameterized_resolver.created_lhs_list),cache.map { |id| [id.name,id.kind.to_s] },grammar.rule_builders.first.rule_counter.increment,grammar.rule_builders.first.midrule_action_counter.increment].to_json
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new));engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',entry.fetch('mode'),algorithm,graph(engine)].to_json
  end
end
if ARGV.include?('--receipt')
  abort 'Source builder contracts changed' unless observations==File.readlines('spec/fixtures/rule_builders/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'builders-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
