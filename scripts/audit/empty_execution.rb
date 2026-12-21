require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(1,'lrama'))
entry=JSON.parse(File.read('spec/fixtures/empty_tokens/execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar=Lrama::Parser.new(entry.fetch('source'),'execution.y').parse
if entry.fetch('mode')=='factory'
  start,item,blank=grammar.rule_builders
  created=grammar.create_rule_builder(start.rule_counter,start.midrule_action_counter)
  created.lhs=item.lhs;created.lhs_location=item.lhs_location
  empty=Lrama::Lexer::Token::Empty.new(location:blank.rhs.first.location)
  created.add_rhs(Lrama::Grammar::Node::RuleRhs::Empty.new(location:empty.location))
  created.add_rhs(blank.action)
  created.complete_input
  grammar.rule_builders=[start,created,item]
end
grammar.prepare
grammar.validate!
states=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
File.open(ARGV.fetch(0),'w') do |out|
  Lrama::Output.new(out:out,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'execution.y',context:Lrama::Context.new(states),grammar:grammar).render
end
