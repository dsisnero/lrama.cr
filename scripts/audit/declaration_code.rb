require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))

def site(location)
  [location.first_line,location.first_column,location.last_line,location.last_column]
end

def token(token)
  [token.class.name.split('::').last,token.s_value,site(token.location)]
end

def record(record)
  [record.class.name.split('::').last,record.ident_or_tags.map { |value| token(value) },token(record.token_code),record.lineno]
end

def parse(text)
  Lrama::Parser.new(text,'declaration.y').parse
end

def root(grammar)
  [grammar.printers,grammar.instance_variable_get(:@destructors),grammar.error_tokens].map { |records| records.map { |value| record(value) } }
end

def identities(grammar)
  [grammar.printers,grammar.instance_variable_get(:@destructors),grammar.error_tokens].map { |records| records.map(&:object_id) }
end

def declarations(grammar, name)
  name == :destructors ? grammar.instance_variable_get(:@destructors) : grammar.public_send(name)
end

def bindings(grammar)
  grammar.symbols.map do |symbol|
    [symbol.id.name,*[:printer,:destructor,:error_token].map do |name|
      value = symbol.public_send(name)
      records = declarations(grammar, {printer: :printers,destructor: :destructors,error_token: :error_tokens}.fetch(name))
      value && [record(value),records.index { |entry| entry.equal?(value) }]
    end]
  end
end

fixtures = JSON.parse(File.read('spec/fixtures/declaration_code/cases.json'))
observations = []
fixtures.fetch('grammars').each do |entry|
  grammar = parse(entry.fetch('source'))
  before = root(grammar)
  stamp = identities(grammar)
  nodes = [Lrama::Grammar::Node::PrinterDecl,Lrama::Grammar::Node::DestructorDecl,Lrama::Grammar::Node::ErrorTokenDecl]
  shared = [grammar.printers,grammar.instance_variable_get(:@destructors),grammar.error_tokens].each_with_index.map do |records,index|
    records.zip(grammar.nodes.grep(nodes[index])).map { |value,node| [value.ident_or_tags.equal?(node.ident_or_tags),value.token_code.equal?(node.code),value.lineno == node.location.first_line] }
  end
  grammar.prepare
  observations << ['root',entry.fetch('name'),before,root(grammar),stamp == identities(grammar),shared,bindings(grammar)].to_json
end
location = Lrama::Lexer::Location.new(grammar_file:Lrama::Lexer::GrammarFile.new('manual.y','plain();'),first_line:1,first_column:0,last_line:1,last_column:8)
selectors = [Lrama::Lexer::Token::Ident.new(s_value:'A',location:location),Lrama::Lexer::Token::Tag.new(s_value:'<value>',location:location)]
code = Lrama::Lexer::Token::UserCode.new(s_value:'plain();',location:location)
%w[Printer Destructor ErrorToken].each do |name|
  value = Lrama::Grammar.const_get(name).new(ident_or_tags:selectors,token_code:code,lineno:99)
  before = record(value)
  selectors << selectors.first
  observations << ['record',name,before,record(value),value.ident_or_tags.equal?(selectors),value.token_code.equal?(code)].to_json
  selectors.pop
end
grammar = parse(fixtures.fetch('grammars')[1].fetch('source'))
{printer: :printers,destructor: :destructors,error_token: :error_tokens}.each do |name,array|
  result = grammar.public_send("add_#{name}",ident_or_tags:selectors,token_code:code,lineno:-2)
  observations << ['append',name.to_s,result.equal?(declarations(grammar,array)),record(result.last),result.last.ident_or_tags.equal?(selectors),result.last.token_code.equal?(code)].to_json
end
printer = Lrama::Grammar::Printer.new(ident_or_tags:selectors,token_code:code,lineno:1)
new_selectors = [Lrama::Lexer::Token::Ident.new(s_value:'B',location:location)]
new_code = Lrama::Lexer::Token::UserCode.new(s_value:'updated($$);',location:location)
returned = (printer.ident_or_tags = new_selectors)
observations << ['setter','selectors',record(printer),returned.equal?(new_selectors)].to_json
returned = (printer.token_code = new_code)
observations << ['setter','code',record(printer),returned.equal?(new_code)].to_json
returned = (printer.lineno = 42)
observations << ['setter','line',record(printer),returned].to_json
grammar = parse(fixtures.fetch('grammars')[1].fetch('source'))
printer = grammar.printers.first
printer.ident_or_tags = new_selectors
printer.token_code = new_code
printer.lineno = 42
grammar.prepare
before = bindings(grammar)
printer.token_code = code
observations << ['mutated-binding',before,bindings(grammar),grammar.printers.first.equal?(printer)].to_json
fixtures.fetch('translations').each do |text|
  location = Lrama::Lexer::Location.new(grammar_file:Lrama::Lexer::GrammarFile.new('translation.y',text),first_line:1,first_column:0,last_line:text.count("\n")+1,last_column:text.split("\n",-1).last.length)
  raw = Lrama::Lexer::Token::UserCode.new(s_value:text,location:location)
  %w[Printer Destructor ErrorToken].each do |name|
    kind = { 'Printer'=>:printer,'Destructor'=>:destructor,'ErrorToken'=>:error_token }.fetch(name)
    value = Lrama::Grammar.const_get(name).new(ident_or_tags:selectors,token_code:raw,lineno:5)
    tag = Lrama::Lexer::Token::Tag.new(s_value:'<value.member>',location:location)
    wrapper = (name == 'Destructor' ? Lrama::Grammar::Code::DestructorCode : Lrama::Grammar::Code::PrinterCode).new(type:kind,token_code:raw,tag:tag)
    refs = wrapper.references.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,ref.ex_tag&.s_value,ref.first_column,ref.last_column] }
    result = begin ['ok',value.translated_code(tag)]; rescue => error; ['error',error.message]; end
    direct = begin ['ok',wrapper.translated_code]; rescue => error; ['error',error.message]; end
    observations << ['translation',name,text,record(value),[wrapper.class.name.split('::').last,wrapper.type.to_s,wrapper.s_value,wrapper.line,wrapper.column,wrapper.token_code.equal?(raw),wrapper.references.equal?(raw.references),refs],result,direct].to_json
  end
end
grammar = parse(fixtures.fetch('grammars')[1].fetch('source'))
printers = [Lrama::Grammar::Printer.new(ident_or_tags:new_selectors,token_code:code,lineno:20)]
errors = [Lrama::Grammar::ErrorToken.new(ident_or_tags:new_selectors,token_code:code,lineno:21)]
grammar.printers = printers
grammar.error_tokens = errors
grammar.prepare
observations << ['replace-arrays',grammar.printers.equal?(printers),grammar.error_tokens.equal?(errors),root(grammar),bindings(grammar)].to_json
if ARGV.include?('--receipt')
  abort 'Source declaration contracts changed' unless observations == File.readlines('spec/fixtures/declaration_code/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'declarations-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
