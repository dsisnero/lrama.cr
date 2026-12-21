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

def builder(value)
  [value.lhs&.name,site(value.lhs_location),value.lhs_alias_name,value.line,token(value.lhs_tag),value.rhs.map { |entry| node(entry) },action(value.action),value.precedence_sym&.id&.name]
end

def signature(values)
  values.map { |value| builder(value) }
end

class SpecializedEmpty < Lrama::Lexer::Token::Empty
end

def parse(text)
  Lrama::Parser.new(text,'empty.y').parse
end

if ARGV.include?('--boundaries')
  value=Lrama::Lexer::Token::Empty.new
  error=begin value.first_line;rescue=>ex;[ex.class.name,ex.message];end
  puts ['coordinates',error,value.location].to_json
  grammar=parse("%token A\n%%\nstart: A;\n")
  original=grammar.rule_builders.first
  builder=grammar.create_rule_builder(original.rule_counter,original.midrule_action_counter)
  node=Lrama::Grammar::Node::RuleRhs::Empty.new(location:value.location)
  error=begin builder.add_rhs(node);rescue=>ex;[ex.class.name,ex.message];end
  puts ['adapter',error,node.location,builder.rhs.empty?,builder.line].to_json
  exit
end

observations=[]
file=Lrama::Lexer::GrammarFile.new('token.y',"head\n  %empty\n")
location=Lrama::Lexer::Location.new(grammar_file:file,first_line:2,first_column:2,last_line:2,last_column:8)
other=Lrama::Lexer::Location.new(grammar_file:file,first_line:1,first_column:0,last_line:1,last_column:4)
['omitted','nil','located','other'].each do |mode|
  value=case mode
  when 'omitted' then Lrama::Lexer::Token::Empty.new
  when 'nil' then Lrama::Lexer::Token::Empty.new(location:nil)
  when 'located' then Lrama::Lexer::Token::Empty.new(location:location)
  else Lrama::Lexer::Token::Empty.new(location:other)
  end
  coordinates=value.location && [value.first_line,value.first_column,value.last_line,value.last_column,value.line,value.column]
  observations << ['constructor',mode,token(value),value.to_s,value.loc.equal?(value.location),coordinates,value==Lrama::Lexer::Token::Empty.new,value==Lrama::Lexer::Token::Ident.new(s_value:'%empty')].to_json
end
special=SpecializedEmpty.new
observations << ['class-guard',special==SpecializedEmpty.new,special==Lrama::Lexer::Token::Empty.new,Lrama::Lexer::Token::Empty.new==special,special.s_value,special.location].to_json
grammar=parse("%token A\n%%\nstart: A;\n")
original=grammar.rule_builders.first
builder=grammar.create_rule_builder(original.rule_counter,original.midrule_action_counter)
value=Lrama::Lexer::Token::Empty.new(location:location)
node=Lrama::Grammar::Node::RuleRhs::Empty.new(location:value.location)
result=builder.add_rhs(node)
observations << ['located-adapter',token(value),node(node),node.location.equal?(value.location),result,builder(builder)].to_json
JSON.parse(File.read('spec/fixtures/empty_tokens/errors.json')).each do |text|
  error=begin parse(text);rescue=>ex;ex.message;end
  observations << ['invalid-empty',text,error].to_json
end
JSON.parse(File.read('spec/fixtures/empty_tokens/cases.json')).each do |entry|
  ['lalr','ielr'].each do |algorithm|
    grammar=parse(entry.fetch('grammar'));grammar.define['lr.type']=algorithm
    before=signature(grammar.rule_builders)
    adapter=nil
    if entry.fetch('name')=='factory'
      original=grammar.rule_builders.first
      value=Lrama::Lexer::Token::Empty.new(location:original.rhs.first.location)
      builder=grammar.create_rule_builder(original.rule_counter,original.midrule_action_counter)
      builder.lhs=original.lhs;builder.lhs_location=original.lhs_location
      node=Lrama::Grammar::Node::RuleRhs::Empty.new(location:value.location)
      builder.add_rhs(node);builder.complete_input
      grammar.rule_builders=[builder]
      adapter=[token(value),node.location.equal?(value.location)]
    end
    edited=signature(grammar.rule_builders)
    grammar.prepare
    sets=grammar.symbols.map { |sym| [sym.number,sym.name,sym.nullable,sym.first_set.map(&:number),Lrama::Bitmap.to_array(sym.first_set_bitmap)] }
    observations << ['prepared',entry.fetch('name'),algorithm,before,edited,signature(grammar.rule_builders),adapter,grammar.rules.map { |value| rule(value) },sets,grammar.sym_to_rules.map { |number,bucket| [number,bucket.map(&:id)] }].to_json
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new));engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',entry.fetch('name'),algorithm,graph(engine)].to_json
  end
end
if ARGV.include?('--receipt')
  abort 'Source Empty contracts changed' unless observations==File.readlines('spec/fixtures/empty_tokens/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'empty-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
