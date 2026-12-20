require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(1,'lrama'))
entry = JSON.parse(File.read('spec/fixtures/parameterized_contracts/execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar = Lrama::Parser.new(entry.fetch('source'),'execution.y').parse
raise 'Wrong inline flag' unless grammar.parameterized_rules.first.inline? == entry.fetch('inline')
grammar.prepare
grammar.validate!
states = Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
File.open(ARGV.fetch(0),'w') do |out|
  Lrama::Output.new(out:out,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'execution.y',context:Lrama::Context.new(states),grammar:grammar).render
end
