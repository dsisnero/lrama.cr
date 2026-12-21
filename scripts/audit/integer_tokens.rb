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
  Lrama::Parser.new(text,'numeric.y').parse
end

def numeric_nodes(grammar)
  grammar.nodes.filter_map do |value|
    case value
    when Lrama::Grammar::Node::ExpectDecl
      ['ExpectDecl',value.number,site(value.location)]
    when Lrama::Grammar::Node::TokenDecl
      ['TokenDecl',value.tokens.map { |entry| [token(entry.id),entry.token_id,entry.alias_name,token(entry.tag),site(entry.location)] },site(value.location)]
    when Lrama::Grammar::Node::PrecedenceDecl
      ['PrecedenceDecl',value.type.to_s,value.number,value.tokens.map { |entry| [token(entry.id),entry.token_id,entry.alias_name,token(entry.tag),site(entry.location)] },site(value.location)]
    end
  end
end

def lexical(text)
  lexer=Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new('numeric.y',text))
  values=[]
  error=begin
    while pair=lexer.next_token
      values << [pair[0].to_s,pair[0].is_a?(Symbol),token(pair[1]),pair[1].to_s]
    end
    nil
  rescue=>ex
    [ex.class.name,ex.message]
  end
  ['lexer',text,values,error].to_json
end

if ARGV.include?('--boundaries')
  puts lexical('-7')
  JSON.parse(File.read('spec/fixtures/integer_tokens/boundaries.json')).each_with_index do |text,index|
    result=begin
      grammar=parse(text);grammar.prepare
      ['ok',grammar.expect,grammar.terms.map { |sym| [sym.name,sym.token_id] }]
    rescue=>ex
      ['error',ex.class.name,ex.message]
    end
    puts ['boundary',index,result].to_json
  end
  exit
end

observations=[]
file=Lrama::Lexer::GrammarFile.new('integer.y','7')
location=Lrama::Lexer::Location.new(grammar_file:file,first_line:1,first_column:0,last_line:1,last_column:1)
JSON.parse(File.read('spec/fixtures/integer_tokens/values.json')).each do |text|
  value=Integer(text,10)
  ['omitted','nil','located'].each do |mode|
    int=mode=='omitted' ? Lrama::Lexer::Token::Int.new(s_value:value) : Lrama::Lexer::Token::Int.new(s_value:value,location:mode=='located' ? location : nil)
    observations << ['constructor',text,mode,token(int),int.s_value.is_a?(String),int.to_s,int.loc.equal?(int.location),int==Lrama::Lexer::Token::Int.new(s_value:value),int==Lrama::Lexer::Token::Base.new(s_value:text),int.errors].to_json
  end
end
['0012','7'].each do |text|
  int=Lrama::Lexer::Token::Int.new(s_value:text,location:location)
  observations << ['string-adapter',token(int),int.s_value.is_a?(String),int.to_s,int==Lrama::Lexer::Token::Int.new(s_value:Integer(text))].to_json
end
JSON.parse(File.read('spec/fixtures/integer_tokens/lexers.json')).each do |text|
  observations << lexical(text) unless text=='-7'
end
JSON.parse(File.read('spec/fixtures/integer_tokens/errors.json')).each do |text|
  error=begin parse(text);rescue=>ex;ex.message;end
  observations << ['diagnostic',text,error].to_json
end
JSON.parse(File.read('spec/fixtures/integer_tokens/cases.json')).each do |entry|
  ['lalr','ielr'].each do |algorithm|
    grammar=parse(entry.fetch('grammar'));grammar.define['lr.type']=algorithm
    intake=numeric_nodes(grammar)
    grammar.prepare
    observations << ['prepared',entry.fetch('name'),algorithm,intake,grammar.expect,grammar.rules.map { |value| rule(value) },grammar.symbols.map { |sym| [sym.number,sym.name,sym.token_id,sym.alias_name,token(sym.tag),sym.nullable] },grammar.precedences.map { |value| [value.type.to_s,value.symbol&.name,value.precedence,value.lineno] }].to_json
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new));engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',entry.fetch('name'),algorithm,graph(engine)].to_json
  end
end
if ARGV.include?('--receipt')
  abort 'Source integer-token contracts changed' unless observations==File.readlines('spec/fixtures/integer_tokens/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'integer-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
