require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(0,'lrama'))

def graph(engine)
  engine.states.map { |state| [state.id, state.kernels.map { |item| [item.rule.id,item.position] }, state.closure.map { |item| [item.rule.id,item.position] },
    state.transitions.map { |transition| [transition.next_sym.number,transition.to_state.id] }, state.reduces.map { |reduce| [reduce.rule.id,reduce.look_ahead&.map(&:number)] }, state.default_reduction_rule&.id] }
end

observations=[]
JSON.parse(File.read('spec/fixtures/semantic_values/execution.json')).each do |entry|
  %w[lalr ielr].each do |algorithm|
    grammar=Lrama::Parser.new(entry.fetch('source'),'semantic.y').parse
    grammar.prepare
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
    engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << [entry.fetch('name'),algorithm,graph(engine)].to_json
  end
end
if ARGV.include?('--receipt')
  raise 'Source semantic state graphs changed' unless observations == File.readlines('spec/fixtures/semantic_values/states.jsonl',chomp:true)
  puts({version:1,tests:[{id:'semantic-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}]}.to_json)
else
  puts observations.join("\n")
end
