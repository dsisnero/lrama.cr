require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(1,'lrama'))
entry=JSON.parse(File.read('spec/fixtures/normalized_rules/execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar=Lrama::Parser.new(entry.fetch('source'),'execution.y').parse
grammar.prepare
grammar.validate!
grammar.rules=grammar.rules.dup
grammar.sym_to_rules=grammar.sym_to_rules.transform_values(&:dup)
if entry['name']=='index-only'
  grammar.sym_to_rules[grammar.rules.last.lhs.number]=[grammar.rules.last]
elsif entry['name']=='replace-action'
  cloned=grammar.rules[-2].dup
  cloned.token_code=grammar.rules.last.token_code
  grammar.rules[-2]=cloned
  grammar.sym_to_rules={}
  grammar.send(:fill_sym_to_rules)
end
states=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
File.open(ARGV.fetch(0),'w') do |out|
  Lrama::Output.new(out:out,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'execution.y',context:Lrama::Context.new(states),grammar:grammar).render
end
