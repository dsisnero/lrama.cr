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
  grammar=Lrama::Parser.new(text,'types.y').parse
  grammar.types.map! { |type| type.id.name=='spare' ? Lrama::Grammar::Type.new(id:Lrama::Grammar::Symbol::Id.new(name:grammar.types.first.id.name,kind:type.id.kind),tag:type.tag,location:type.location) : type }
  grammar
end

def types(values)
  values.map { |value| [[value.id.name,value.id.kind.to_s],token(value.tag)] }
end

def resolved(grammar)
  grammar.symbols.map { |sym| [sym.number,sym.name,sym.term?,token(sym.tag)] }
end

def edit(grammar,mode)
  original=grammar.types
  replacement=original.reverse
  grammar.types=replacement
  case mode
  when 'clear' then replacement.clear
  when 'record' then replacement[-1]=Lrama::Grammar::Type.new(id:original.first.id,tag:nil)
  when 'accept' then replacement << Lrama::Grammar::Type.new(id:Lrama::Grammar::Symbol::Id.new(name:'$accept',kind: :ident),tag:original.first.tag)
  when 'missing','terminal'
    id=Lrama::Grammar::Symbol::Id.new(name:mode=='missing' ? 'unknown' : 'A',kind: :ident)
    replacement << Lrama::Grammar::Type.new(id:id,tag:original.first.tag)
  end
  if mode=='append'
    token=Lrama::Lexer::Token::Ident.new(s_value:'start',location:grammar.rule_builders.first.lhs_location)
    grammar.add_type(id:token,tag:nil)
  end
  [original,replacement]
end

observations=[]
grammar=parse("%token A\n%type <first> start\n%type <second> spare\n%%\nstart: A;\n")
original=grammar.types;replacement=original.reverse
result=(grammar.types=replacement)
observations << ['replace',types(original),types(replacement),result.equal?(replacement),grammar.types.equal?(replacement),replacement.first.equal?(original.last)].to_json
replacement.clear
observations << ['clear',types(original),types(grammar.types),grammar.types.equal?(replacement)].to_json
id_token=Lrama::Lexer::Token::Ident.new(s_value:'start',location:grammar.rule_builders.first.lhs_location)
result=grammar.types << Lrama::Grammar::Type.new(id:Lrama::Grammar::Symbol::Id.from_token(id_token),tag:original.first.tag)
observations << ['append',types(result),result.equal?(replacement),result.first.tag.equal?(original.first.tag),result.first.id.equal?(original.first.id)].to_json
replacement[0]=Lrama::Grammar::Type.new(id:original.first.id,tag:nil)
observations << ['replace-record',types(original),types(replacement),replacement.first.id.equal?(original.first.id),replacement.first.equal?(original.first)].to_json
grammar.prepare
before=resolved(grammar); rules=grammar.rules; index=grammar.sym_to_rules
grammar.types=[]
observations << ['after-prepare',types(grammar.types),before,resolved(grammar),grammar.rules.equal?(rules),grammar.sym_to_rules.equal?(index)].to_json
JSON.parse(File.read('spec/fixtures/type_registry/cases.json')).each do |entry|
  ['lalr','ielr'].each do |algorithm|
    grammar=parse(entry.fetch('grammar'));grammar.define['lr.type']=algorithm
    original,replacement=edit(grammar,entry.fetch('mode'))
    before=types(grammar.types)
    if ['missing','terminal'].include?(entry.fetch('mode'))
      error=begin grammar.prepare;nil;rescue => ex;ex.message;end
      observations << ['error',entry.fetch('mode'),algorithm,before,error,types(grammar.types),resolved(grammar),grammar.rules.map { |value| rule(value) }].to_json
      next
    end
    grammar.prepare
    references=grammar.rules.map { |value| value.token_code&.references&.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,token(ref.ex_tag),ref.first_column,ref.last_column] } }
    observations << ['prepared',entry.fetch('mode'),algorithm,before,types(grammar.types),types(original),grammar.types.equal?(replacement),grammar.types.map { |value| original.any? { |old| old.equal?(value) } },resolved(grammar),grammar.rules.map { |value| rule(value) },references,grammar.nterms.map { |sym| [sym.name,grammar.types.any? { |type| type.tag && sym.tag.equal?(type.tag) }] }].to_json
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new));engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',entry.fetch('mode'),algorithm,graph(engine)].to_json
  end
end
boundaries,observations=observations.partition { |row| value=JSON.parse(row);value[0]=='prepared' && value[1]=='midrule' }
if ARGV.include?('--boundaries')
  puts boundaries
  exit
end
if ARGV.include?('--receipt')
  abort 'Source type registry changed' unless observations==File.readlines('spec/fixtures/type_registry/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'types-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
