require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))

fixtures = JSON.parse(File.read('spec/fixtures/lexer_tokens/cases.json'))
observations = []
file = Lrama::Lexer::GrammarFile.new('token.y', "first\n  é中 name\nlast")
location = Lrama::Lexer::Location.new(grammar_file:file,first_line:2,first_column:2,last_line:2,last_column:6)
other = Lrama::Lexer::Location.new(grammar_file:file,first_line:1,first_column:0,last_line:1,last_column:1)
classes = %w[Base Ident Tag Str Char Empty Token UserCode].map { |name| Lrama::Lexer::Token.const_get(name) }
classes.each do |klass|
  fixtures.fetch('values').each do |text|
    token = klass.name.end_with?('::Empty') ? klass.new(location:location) : klass.new(s_value:text,location:location)
    same = klass.name.end_with?('::Empty') ? klass.new(location:other) : klass.new(s_value:text,location:other)
    token.referred = false
    before = [token.referred,token.errors.dup]
    token.referred = true
    observations << ['token',klass.name.split('::').last,text,token.s_value,token.to_s,"#{token}",token.loc.equal?(location),[token.line,token.column,token.first_line,token.first_column,token.last_line,token.last_column],before,[token.referred,token.errors],token == same,token == Lrama::Lexer::Token::Ident.new(s_value:token.s_value,location:location),token == nil].to_json
  end
end
fixtures.fetch('tags').each do |text|
  token = Lrama::Lexer::Token::Tag.new(s_value:text,location:location)
  result = begin ['ok',token.member]; rescue => error; ['error',error.message]; end
  observations << ['tag',text,result].to_json
end
fixtures.fetch('chars').each do |text|
  token = Lrama::Lexer::Token::Char.new(s_value:text,location:location)
  errors = token.errors
  errors << 'existing'
  first = token.validate
  first_value = first.is_a?(Array) ? first.dup : first
  second = token.validate
  observations << ['validate',text,first_value,second,token.errors,token.errors.equal?(errors)].to_json
end
base = Lrama::Lexer::Token::Base.new(s_value:'name',location:location)
observations << ['base-validate',base.validate,base.errors].to_json
code = Lrama::Lexer::Token::UserCode.new(s_value:'plain',location:location)
tag = Lrama::Lexer::Token::Tag.new(s_value:'<val>',location:location)
code.tag = tag
set = [code.tag.s_value,code.tag.equal?(tag)]
code.tag = nil
observations << ['tag-metadata',set,code.tag].to_json
[[0,2],[3,7],[7,8]].each do |left,right|
  token = Lrama::Lexer::Token::UserCode.new(s_value:"é中\n name",location:Lrama::Lexer::Location.new(grammar_file:file,first_line:2,first_column:2,last_line:3,last_column:5))
  reference = Lrama::Grammar::Reference.new(type: :dollar,name:'bad',first_column:left,last_column:right)
  result = begin token.invalid_ref(reference,'invalid reference'); rescue => error; error.message; end
  observations << ['invalid-ref',left,right,result].to_json
end
def consumer(text)
  grammar = Lrama::Parser.new(text,'consumer.y').parse
  grammar.prepare
  ['ok',grammar.terms.map { |term| [term.id.name,term.token_id] }]
rescue => error
  raise if error.is_a?(NoMethodError)
  ['error',error.message]
end
fixtures.fetch('grammars').each_with_index do |text,index|
  observations << ['consumer',index,consumer(text)].to_json
end
boundaries = fixtures.fetch('boundaries').each_with_index.map { |text,index| ['integer-boundary',index,consumer(text)].to_json }
raw_integer = Lrama::Lexer::Token::Int.new(s_value:10,location:location)
metadata = Lrama::Lexer::Token::Base.new(s_value:'name',location:location)
boundaries << ['native-domain',raw_integer.s_value,raw_integer.to_s,metadata.referred].to_json
if ARGV.include?('--receipt')
  abort 'Source token contracts changed' unless observations == File.readlines('spec/fixtures/lexer_tokens/oracle.jsonl',chomp:true)
  abort 'Source token boundaries changed' unless boundaries == File.readlines('spec/fixtures/lexer_tokens/source-boundaries.jsonl',chomp:true)
  count = observations.size + boundaries.size
  puts JSON.generate(version:1,tests:[{id:'tokens-source',collected:count,executed:count,passed:count,skipped:0}])
elsif ARGV.include?('--boundaries')
  puts boundaries
else
  puts observations
end
