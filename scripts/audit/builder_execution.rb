require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(1,'lrama'))
entry=JSON.parse(File.read('spec/fixtures/rule_builders/execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar=Lrama::Parser.new(entry.fetch('source'),'execution.y').parse
original=grammar.rule_builders
replacement=case entry.fetch('mode')
when 'select' then [original.first,original.last]
when 'factory'
  created=grammar.create_rule_builder(original.first.rule_counter,original.first.midrule_action_counter)
  created.lhs=original[1].lhs
  created.lhs_location=original[1].lhs_location
  original.last.rhs.each { |node| created.add_rhs(node) }
  created.add_rhs(original[1].action)
  created.complete_input
  [original.first,created]
else [original.first]
end
grammar.rule_builders=replacement
if entry.fetch('mode')=='parameterized'
  saved=replacement.first
  replacement.clear
  grammar.add_rule_builder(saved)
end
grammar.prepare
grammar.validate!
states=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
File.open(ARGV.fetch(0),'w') do |out|
  Lrama::Output.new(out:out,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'execution.y',context:Lrama::Context.new(states),grammar:grammar).render
end
