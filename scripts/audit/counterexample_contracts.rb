require 'json'
require 'stringio'
require File.expand_path('lib/lrama',ARGV.fetch(0,'lrama'))

class MissingCounterexamplePath < Lrama::Counterexamples
  private
  def shortest_path(*)
    nil
  end
end

class ProjectedCounterexample < Lrama::Counterexamples::Example
  def initialize(projection,conflict,symbol,engine)
    @projection=projection
    super(nil,nil,conflict,symbol,engine)
  end
  def path1; @projection; end
  def path2; @projection; end
end

def build(text,mode)
  grammar=Lrama::Parser.new(text,'counterexample.y').parse
  grammar.define['lr.type']=mode
  grammar.prepare;grammar.validate!
  states=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
  states.compute;states.compute_ielr if mode=='ielr'
  [grammar,states]
end

def point(value)
  [value.id,value.state.id,value.item.rule_id,value.item.position,value.type.to_s]
end

def path(value)
  value&.map { |entry| point(entry) }
end

def tree(value)
  value && [value.item.rule_id,value.item.position,tree(value.left),tree(value.right)]
end

def graph(states)
  states.states.map { |state| [state.id,state.kernels.map { |item| [item.rule_id,item.position] },state.closure.map { |item| [item.rule_id,item.position] },
    state.transitions.map { |step| [step.next_sym.number,step.to_state.id] },state.reduces.map { |reduce| [reduce.rule.id,reduce.look_ahead&.map(&:number)] },state.default_reduction_rule&.id,
    state.conflicts.map { |conflict| [conflict.type.to_s,conflict.symbols.map(&:number)] }] }
end

def example(value)
  one,two=value.derivations1,value.derivations2
  [value.type.to_s,value.conflict_symbol.number,path(value.path1),path(value.path2),
   [value.path1_item.rule_id,value.path1_item.position],[value.path2_item.rule_id,value.path2_item.position],tree(one),tree(two),
   one.render_strings_for_report,two.render_strings_for_report,one.render_for_report,two.render_for_report,
   one.equal?(value.derivations1),two.equal?(value.derivations2),one.equal?(two)]
end

observations,errors=[],[]
first=nil
JSON.parse(File.read('spec/fixtures/counterexample_contracts/cases.json')).each do |entry|
  %w[lalr ielr].each do |mode|
    grammar,states=build(entry.fetch('source'),mode)
    engine=Lrama::Counterexamples.new(states)
    before=graph(states)
    observations << ['graph',entry.fetch('name'),mode,before].to_json
    transitions=engine.transitions.map { |(item,sym),target| [point(item),sym.number,point(target)] }
    productions=engine.productions.map { |item,targets| [point(item),targets.map { |target| point(target) }] }
    observations << ['search',entry.fetch('name'),mode,transitions,productions].to_json
    results=states.states.filter_map do |state|
      next unless state.has_conflicts?
      values=engine.compute(state)
      first ||= [engine,values.first] unless values.empty?
      [state.id,values.map { |value| example(value) }]
    end
    observations << ['examples',entry.fetch('name'),mode,results].to_json
    output=StringIO.new
    reporter=Lrama::Reporter.new(counterexamples:true,grammar:true,itemsets:true,lookaheads:true,solved:true)
    reporter.report(output,states)
    repeated=StringIO.new;reporter.report(repeated,states)
    observations << ['report',entry.fetch('name'),mode,output.string,output.string==repeated.string,before==graph(states)].to_json
  end
end
engine,original=first
[nil,[],original.path1].each_with_index do |left,li|
  [nil,[],original.path2].each_with_index do |right,ri|
    value=Lrama::Counterexamples::Example.new(left,right,original.conflict,original.conflict_symbol,engine)
    observations << ['constructor',li,ri,path(value.path1),path(value.path2),value.type.to_s,value.conflict.equal?(original.conflict),value.conflict_symbol.equal?(original.conflict_symbol),value.path1.equal?(left),value.path2.equal?(right)].to_json
  end
end
[nil,[]].each_with_index do |items,index|
  value=Lrama::Counterexamples::Example.new(items,items,original.conflict,original.conflict_symbol,engine)
  %w[path1_item path2_item derivations1 derivations2].each do |method|
    begin
      value.public_send(method)
      raise 'Expected invalid path query to fail'
    rescue NoMethodError => error
      errors << ['invalid',index,method,error.class.name,error.message,path(value.path1),path(value.path2)].to_json
    end
  end
end
left,right=original.path1.dup,original.path2.dup
value=Lrama::Counterexamples::Example.new(left,right,original.conflict,original.conflict_symbol,engine)
one,two=value.derivations1,value.derivations2
before=[tree(one),tree(two),one.render_for_report,two.render_for_report]
left.clear;right.clear
observations << ['cached',path(value.path1),path(value.path2),one.equal?(value.derivations1),two.equal?(value.derivations2),before,[tree(one),tree(two),one.render_for_report,two.render_for_report]].to_json
projected=ProjectedCounterexample.new(original.path1,original.conflict,original.conflict_symbol,engine)
observations << ['projection',path(projected.path1),path(projected.path2),tree(projected.derivations1),tree(projected.derivations2),projected.derivations1.render_for_report,projected.derivations2.render_for_report,projected.derivations1.equal?(projected.derivations1)].to_json
%w[path1_item path2_item].each do |method|
  begin
    projected.public_send(method)
    raise 'Expected stored missing path to fail'
  rescue NoMethodError => error
    errors << ['projected-stored',method,error.class.name,error.message,path(projected.path1),path(projected.path2)].to_json
  end
end
JSON.parse(File.read('spec/fixtures/counterexample_contracts/cases.json')).first(2).each do |entry|
  _,states=build(entry.fetch('source'),'lalr')
  state=states.states.find(&:has_conflicts?)
  values=MissingCounterexamplePath.new(states).compute(state)
  observations << ['missing-search',entry.fetch('name'),values.map { |value| [value.type.to_s,value.conflict_symbol.number,path(value.path1),path(value.path2)] }].to_json
end
if ARGV.include?('--boundaries')
  puts errors
elsif ARGV.include?('--receipt')
  raise 'Source counterexample payload changed' unless observations==File.readlines('spec/fixtures/counterexample_contracts/oracle.jsonl',chomp:true)
  raise 'Source counterexample boundaries changed' unless errors==File.readlines('spec/fixtures/counterexample_contracts/source-boundaries.jsonl',chomp:true)
  count=observations.size+errors.size
  puts({version:1,tests:[{id:'counterexample-source',collected:count,executed:count,passed:count,skipped:0}]}.to_json)
else
  puts observations
end
