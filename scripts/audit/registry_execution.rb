require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(1,'lrama'))
entry = JSON.parse(File.read('spec/fixtures/parameterized_registry/execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar = Lrama::Parser.new(entry.fetch('source'),'execution.y').parse
supplied = Lrama::Parser.new(entry.fetch('source_donor'),'execution.y').parse.parameterized_rules
case entry.fetch('mode')
when 'replace' then grammar.parameterized_resolver.rules = supplied
when 'append' then grammar.add_parameterized_rule(supplied.first)
when 'prepend' then grammar.prepend_parameterized_rules(supplied)
else raise 'Unknown mode'
end
raise 'Detached registry' unless grammar.parameterized_rules.equal?(grammar.parameterized_resolver.rules)
grammar.prepare
grammar.validate!
states = Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
File.open(ARGV.fetch(0),'w') do |out|
  Lrama::Output.new(out:out,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'execution.y',context:Lrama::Context.new(states),grammar:grammar).render
end
