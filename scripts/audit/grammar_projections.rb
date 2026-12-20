require 'json'
source_root = ARGV.fetch(0, 'lrama')
require File.expand_path('lib/lrama', source_root)

HOOKS = {
  after_shift: Lrama::Grammar::Node::AfterShiftDecl,
  before_reduce: Lrama::Grammar::Node::BeforeReduceDecl,
  after_reduce: Lrama::Grammar::Node::AfterReduceDecl,
  after_shift_error_token: Lrama::Grammar::Node::AfterShiftErrorTokenDecl,
  after_pop_stack: Lrama::Grammar::Node::AfterPopStackDecl
}.freeze

def token_value(token)
  return nil unless token
  loc = token.location
  [token.class.name.split('::').last, token.s_value, [loc.first_line,loc.first_column,loc.last_line,loc.last_column]]
end

def translated(code)
  ['ok',code.translated_code]
rescue => error
  ['error',error.message]
end

def code_value(code)
  return nil unless code
  references = code.references.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,ref.ex_tag&.s_value,ref.first_column,ref.last_column] }
  [code.class.name.split('::').last,code.type.to_s,token_value(code.token_code),code.s_value,code.line,code.column,references,code.references.equal?(code.token_code.references),translated(code)]
end

def root_value(grammar)
  hooks = HOOKS.map do |name,klass|
    token = grammar.public_send(name)
    node = grammar.nodes.grep(klass).last
    [name.to_s,token_value(token),token.equal?(node&.id)]
  end
  action_node = grammar.nodes.grep(Lrama::Grammar::Node::InitialActionDecl).last
  union_node = grammar.nodes.grep(Lrama::Grammar::Node::UnionDecl).last
  union = grammar.union
  [hooks,code_value(grammar.initial_action),grammar.initial_action&.token_code.equal?(action_node&.code),
   union && [union.lineno,union.braces_less_code,code_value(union.code),union.code.token_code.equal?(union_node&.code)],
   grammar.percent_codes.map { |code| [code.name,code.code] }]
end

def identities(grammar)
  HOOKS.keys.map { |name| grammar.public_send(name)&.object_id } + [grammar.initial_action&.object_id,grammar.union&.object_id,grammar.union&.code&.object_id]
end

observations = []
JSON.parse(File.read('spec/fixtures/grammar_projections/cases.json')).each do |entry|
  grammar = Lrama::Parser.new(entry.fetch('source'),'projections.y').parse
  before = root_value(grammar)
  stamp = identities(grammar)
  grammar.prepare
  observations << ['root',entry.fetch('name'),before,root_value(grammar),stamp == identities(grammar)].to_json
end
grammar = Lrama::Parser.new("%%\nstart: %empty;\n",'manual.y').parse
file = Lrama::Lexer::GrammarFile.new('manual.y',"handler\n  payload;")
ident = Lrama::Lexer::Token::Ident.new(s_value:'handler', location:Lrama::Lexer::Location.new(grammar_file:file,first_line:1,first_column:0,last_line:1,last_column:7))
token = Lrama::Lexer::Token::UserCode.new(s_value:'payload;', location:Lrama::Lexer::Location.new(grammar_file:file,first_line:2,first_column:2,last_line:2,last_column:10))
HOOKS.each_key { |name| grammar.public_send("#{name}=",ident) }
grammar.initial_action = Lrama::Grammar::Code::InitialActionCode.new(type: :initial_action,token_code:token)
wrapper = Lrama::Grammar::Code::NoReferenceCode.new(type: :union,token_code:token)
result = grammar.set_union(wrapper,99)
percent_codes = grammar.add_percent_code(id:ident,code:token)
observations << ['manual',root_value(grammar),result.equal?(grammar.union),result.code.equal?(wrapper),percent_codes.equal?(grammar.percent_codes)].to_json
HOOKS.each_key { |name| grammar.public_send("#{name}=",nil) }
grammar.initial_action = nil
grammar.percent_codes.clear
observations << ['cleared',root_value(grammar)].to_json
['Code','NoReferenceCode','InitialActionCode'].each do |name|
  klass = name == 'Code' ? Lrama::Grammar::Code : Lrama::Grammar::Code.const_get(name)
  first = Lrama::Lexer::Location.new(grammar_file:Lrama::Lexer::GrammarFile.new('first.y','abc'),first_line:1,first_column:0,last_line:1,last_column:3)
  other = Lrama::Lexer::Location.new(grammar_file:Lrama::Lexer::GrammarFile.new('other.y','abc'),first_line:1,first_column:1,last_line:1,last_column:3)
  left = klass.new(type: :union,token_code:Lrama::Lexer::Token::UserCode.new(s_value:'abc',location:first))
  same = klass.new(type: :union,token_code:Lrama::Lexer::Token::UserCode.new(s_value:'abc',location:other))
  observations << ['equality',name,left == same,left == klass.new(type: :param,token_code:same.token_code),left == klass.new(type: :union,token_code:Lrama::Lexer::Token::UserCode.new(s_value:'different',location:other)),left == Lrama::Grammar::Code.new(type: :union,token_code:same.token_code),left == nil].to_json
end
['plain','$$','@$','$:$','$1','@1','$:1','$foo','@foo','$:foo'].each do |text|
  location = Lrama::Lexer::Location.new(grammar_file:Lrama::Lexer::GrammarFile.new('code.y',text),first_line:1,first_column:0,last_line:1,last_column:text.length)
  token = Lrama::Lexer::Token::UserCode.new(s_value:text,location:location)
  observations << ['translation',text,code_value(Lrama::Grammar::Code::NoReferenceCode.new(type: :union,token_code:token)),code_value(Lrama::Grammar::Code::InitialActionCode.new(type: :initial_action,token_code:token))].to_json
end
if ARGV.include?('--receipt')
  abort 'Source grammar projections changed' unless observations == File.readlines('spec/fixtures/grammar_projections/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'projections-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
