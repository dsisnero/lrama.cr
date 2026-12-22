require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(1,'lrama'))
entry=JSON.parse(File.read('spec/fixtures/semantic_values/execution.json')).fetch(Integer(ARGV.fetch(2)))
grammar=Lrama::Parser.new(entry.fetch('source'),'semantic.y').parse
grammar.prepare
grammar.validate!
states=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
states.compute_ielr if ARGV.include?('--ielr')
File.open(ARGV.fetch(0),'w') do |output|
  Lrama::Output.new(out:output,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'semantic.y',context:Lrama::Context.new(states),grammar:grammar,error_recovery:entry.fetch('recovery')).render
end
