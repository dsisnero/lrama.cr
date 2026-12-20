require 'stringio'
require File.expand_path('lib/lrama', ARGV.fetch(1, 'lrama'))
grammar = Lrama::Parser.new(File.read('spec/fixtures/auxiliary_code/source.y'),'aux.y').parse
grammar.prepare
states = Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
out = StringIO.new
output = Lrama::Output.new(out:out,output_file_path:ARGV.fetch(0),template_name:'bison/yacc.c',grammar_file_path:'aux.y',context:Lrama::Context.new(states),grammar:grammar)
grammar.aux.prologue = File.read('spec/fixtures/auxiliary_code/updated-source-prologue.txt')
grammar.aux.epilogue = File.read('spec/fixtures/auxiliary_code/updated-source-epilogue.txt')
output.render
File.write(ARGV.fetch(0),out.string)
