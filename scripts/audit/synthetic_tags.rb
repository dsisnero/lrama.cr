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
  Lrama::Parser.new(text,'synthetic.y').parse
end

def refs(code)
  code.references.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,token(ref.ex_tag),ref.first_column,ref.last_column] }
end

observations=[]
file=Lrama::Lexer::GrammarFile.new('tag.y','<value>')
location=Lrama::Lexer::Location.new(grammar_file:file,first_line:1,first_column:0,last_line:1,last_column:7)
['<value>','<member.path>','<>','<é中>'].each do |text|
  ['omitted','nil','located'].each do |mode|
    value=case mode
    when 'omitted' then Lrama::Lexer::Token::Tag.new(s_value:text)
    when 'nil' then Lrama::Lexer::Token::Tag.new(s_value:text,location:nil)
    else Lrama::Lexer::Token::Tag.new(s_value:text,location:location)
    end
    located=Lrama::Lexer::Token::Tag.new(s_value:text,location:location)
    observations << ['tag',text,mode,token(value),value.loc.equal?(value.location),value.member,value.to_s,value==located,located==value].to_json
  end
end
['$<value>$ = $<value>1;', '$<é中>out = $<é中>[item];', '$<value>1 + @1 + $:1;', '"$<ignored>1"; /* $<ignored>2 */ $<value>$;'].each do |text|
  [false,true].each do |located|
    code=Lrama::Lexer::Token::UserCode.new(s_value:text,location:located ? location : nil)
    values=code.references
    observations << ['references',text,located,token(code),refs(code),values.equal?(code.references),values.map { |ref| ref.ex_tag && ref.ex_tag.equal?(code.references[values.index(ref)].ex_tag) }].to_json
  end
end
['emit($$);','site(@$);'].each do |text|
  [false,true].each do |located|
    code=Lrama::Lexer::Token::UserCode.new(s_value:text,location:located ? location : nil)
    tag=Lrama::Lexer::Token::Tag.new(s_value:'<value>')
    wrapper=Lrama::Grammar::Code::PrinterCode.new(type: :printer,token_code:code,tag:tag)
    observations << ['printer',text,located,token(tag),token(code),wrapper.translated_code,refs(code)].to_json
  end
end
error_file=Lrama::Lexer::GrammarFile.new('error.y','$<value>1')
error_location=Lrama::Lexer::Location.new(grammar_file:error_file,first_line:1,first_column:0,last_line:1,last_column:9)
code=Lrama::Lexer::Token::UserCode.new(s_value:'$<value>1',location:error_location)
error=begin code.invalid_ref(code.references.first,'invalid reference');rescue => ex;ex.message;end
observations << ['located-error',error].to_json
JSON.parse(File.read('spec/fixtures/synthetic_tags/cases.json')).each do |entry|
  ['lalr','ielr'].each do |algorithm|
    grammar=parse(entry.fetch('grammar'));grammar.define['lr.type']=algorithm
    grammar.prepare
    observations << ['prepared',entry.fetch('name'),algorithm,grammar.rules.map { |value| rule(value) },grammar.rules.map { |value| value.token_code && refs(value.token_code) },grammar.symbols.map { |sym| [sym.number,sym.name,token(sym.tag)] }].to_json
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new));engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',entry.fetch('name'),algorithm,graph(engine)].to_json
  end
end
if ARGV.include?('--receipt')
  abort 'Source synthetic tag contracts changed' unless observations==File.readlines('spec/fixtures/synthetic_tags/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'tags-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
