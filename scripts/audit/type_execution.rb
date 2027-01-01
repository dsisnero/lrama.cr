require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(1,'lrama'))
entry=JSON.parse(File.read('spec/fixtures/type_registry/execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar=Lrama::Parser.new(entry.fetch('source'),'execution.y').parse
grammar.types.map!.with_index { |type,index| index>=2 ? Lrama::Grammar::Type.new(id:Lrama::Grammar::Symbol::Id.new(name:grammar.types[index-2].id.name,kind:type.id.kind),tag:type.tag,location:type.location) : type } if entry.fetch('mode')=='reverse'
original=grammar.types
tag=grammar.find_symbol_by_s_value!('NUM').tag
if entry.fetch('mode')=='reverse'
  grammar.types=original.reverse
elsif entry.fetch('mode')=='clear-append'
  grammar.types=[]
  original.each do |type|
    id=Lrama::Lexer::Token::Ident.new(s_value:type.id.name,location:type.tag.location)
    grammar.types << Lrama::Grammar::Type.new(id:Lrama::Grammar::Symbol::Id.from_token(id),tag:tag)
  end
else
  grammar.types=original.map { |type| Lrama::Grammar::Type.new(id:type.id,tag:tag) }
end
grammar.prepare
grammar.validate!
states=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
File.open(ARGV.fetch(0),'w') do |out|
  Lrama::Output.new(out:out,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'execution.y',context:Lrama::Context.new(states),grammar:grammar).render
end
