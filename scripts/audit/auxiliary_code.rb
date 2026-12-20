require 'json'
require 'stringio'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))

def parse(text)
  Lrama::Parser.new(text,'aux.y').parse
end

def snapshot(aux)
  [aux.prologue,aux.epilogue,aux.prologue_first_lineno,aux.epilogue_first_lineno]
end

fixtures = JSON.parse(File.read('spec/fixtures/auxiliary_code/cases.json'))
observations = []
fixtures.fetch('grammars').each do |entry|
  grammar = parse(entry.fetch('source'))
  aux = grammar.aux
  before = snapshot(aux)
  grammar.prepare
  observations << ['parsed',entry.fetch('name'),before,snapshot(grammar.aux),grammar.aux.equal?(aux)].to_json
end
aux = Lrama::Grammar::Auxiliary.new
observations << ['default',snapshot(aux)].to_json
fixtures.fetch('values').each do |prologue,epilogue,first,last|
  result = [(aux.prologue = prologue),(aux.epilogue = epilogue),(aux.prologue_first_lineno = first),(aux.epilogue_first_lineno = last)]
  observations << ['aux-setters',result,snapshot(aux)].to_json
end
grammar = parse(fixtures.fetch('grammars')[1].fetch('source'))
aux = grammar.aux
fixtures.fetch('values').each do |prologue,epilogue,first,last|
  result = [(grammar.prologue = prologue),(grammar.epilogue = epilogue),(grammar.prologue_first_lineno = first),(grammar.epilogue_first_lineno = last)]
  observations << ['root-writers',result,snapshot(grammar.aux),grammar.aux.equal?(aux)].to_json
end
# Compare scoped inserted-snippet presence/order, not unrelated C/Crystal output.
grammar = parse("%{OLD_PROLOGUE_MARKER%}\n%%\nstart: %empty;\n%%OLD_EPILOGUE_MARKER")
grammar.prepare
states = Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
states.compute
out = StringIO.new
output = Lrama::Output.new(out:out,output_file_path:'generated.c',template_name:'bison/yacc.c',grammar_file_path:'aux.y',context:Lrama::Context.new(states),grammar:grammar)
[["NEW_PROLOGUE_MARKER\né中", "NEW_EPILOGUE_MARKER\nline"], [nil,nil], ['', ''], ['FINAL_PROLOGUE_MARKER','FINAL_EPILOGUE_MARKER']].each do |prologue,epilogue|
  grammar.aux.prologue = prologue
  grammar.aux.epilogue = epilogue
  out.truncate(0);out.rewind
  output.render
  rendered = out.string
  values = ['OLD_PROLOGUE_MARKER','OLD_EPILOGUE_MARKER','NEW_PROLOGUE_MARKER','NEW_EPILOGUE_MARKER','FINAL_PROLOGUE_MARKER','FINAL_EPILOGUE_MARKER']
  hits = values.map { |text| [text,rendered.scan(text).size] }
  ordered = prologue && epilogue && !prologue.empty? && !epilogue.empty? ? rendered.index(prologue) < rendered.index(epilogue) : nil
  observations << ['output',snapshot(grammar.aux),hits,ordered].to_json
end
class AuxiliaryAuditOverride < Lrama::Grammar
  def aux
    @public_view ||= Lrama::Grammar::Auxiliary.new
  end
  def stored_aux
    @aux
  end
end
custom = AuxiliaryAuditOverride.new(Lrama::Grammar::Counter.new(0),Lrama::Grammar::Counter.new(0),false)
returns = [(custom.prologue = 'private prologue'),(custom.epilogue = 'private epilogue'),(custom.prologue_first_lineno = 2),(custom.epilogue_first_lineno = 3)]
observations << ['overridden-reader',returns,snapshot(custom.stored_aux),snapshot(custom.aux)].to_json
if ARGV.include?('--receipt')
  abort 'Source auxiliary contracts changed' unless observations == File.readlines('spec/fixtures/auxiliary_code/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'auxiliary-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
