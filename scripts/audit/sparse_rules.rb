require 'json'
require File.expand_path('lib/lrama', ARGV.fetch(0,'lrama'))

def site(value)
  value && [value.first_line,value.first_column,value.last_line,value.last_column]
end

def snapshot(value)
  [value.id,value._lhs&.name,value.lhs&.name,value.lhs_tag&.s_value,
   value._rhs&.map { |id| [id.name,id.kind.to_s] },value.rhs&.map { |sym| [sym.number,sym.name,sym.term] },
   value.token_code&.s_value,value.position_in_original_rule_rhs,value.nullable,value.precedence_sym&.name,
   value.lineno,site(value._lhs_location),value._rhs_locations&.map { |loc| site(loc) },(value.original_rule && [value.original_rule.id])]
end

def graph(engine)
  engine.states.map { |state| [state.id,state.kernels.map { |item| [item.rule.id,item.position] },state.closure.map { |item| [item.rule.id,item.position] },
    state.transitions.map { |transition| [transition.next_sym.number,transition.to_state.id] },state.reduces.map { |reduce| [reduce.rule.id,reduce.look_ahead&.map(&:number)] },state.default_reduction_rule&.id] }
end

def code_rule(entry)
  Lrama::Grammar::Rule.new(token_code:Lrama::Lexer::Token::UserCode.new(s_value:entry.fetch('code')),position_in_original_rule_rhs:entry.fetch('position'))
end

def context
  Lrama::Parser.new("%%\nstart:;\n",'context.y').parse
end

fixture=JSON.parse(File.read('spec/fixtures/sparse_rules/cases.json'))
observations=[]
errors=[]
raw_id=Lrama::Grammar::Symbol::Id.new(name:'NUM',kind: :ident)
symbol=Lrama::Grammar::Symbol.new(id:raw_id,term:true)
[nil,[],[raw_id]].each_with_index do |raw,ri|
  [nil,[],[symbol]].each_with_index do |rhs,si|
    value=Lrama::Grammar::Rule.new(_rhs:raw,rhs:rhs)
    observations << ['constructor',ri,si,snapshot(value),value._rhs.equal?(raw),value.rhs.equal?(rhs)].to_json
  end
end
value=Lrama::Grammar::Rule.new
other=Lrama::Grammar::Rule.new(_rhs:[],rhs:nil)
observations << ['sparse',snapshot(value),value==other,value==Lrama::Grammar::Rule.new(rhs:[]),value.initial_rule?,value.precedence&.precedence,value.contains_at_reference?,value.translated_code(context)].to_json
raw,rhs=[raw_id],[symbol]
value._rhs=raw;value.rhs=rhs
observations << ['assigned',snapshot(value),value._rhs.equal?(raw),value.rhs.equal?(rhs)].to_json
raw.clear;rhs.clear
observations << ['mutated',snapshot(value),value.empty_rule?].to_json
replacement=[symbol];returned=value.rhs=replacement
observations << ['replaced',snapshot(value),value.rhs.equal?(replacement),returned.equal?(replacement),rhs.empty?].to_json
value._rhs=nil;returned=value.rhs=nil
observations << ['reset',snapshot(value),returned.nil?,value==Lrama::Grammar::Rule.new].to_json
fixture.fetch('actions').each_with_index do |entry,index|
  [false,true].each do |original|
    value=code_rule(entry)
    value.original_rule=Lrama::Grammar::Rule.new if original
    observations << ['action',index,original,value.translated_code(context),value.contains_at_reference?,snapshot(value)].to_json
  end
end
[false,true].each do |resolved|
  %w[empty_rule? display_name display_name_without_action as_comment with_actions to_diagrams].each do |method|
    value=Lrama::Grammar::Rule.new(lhs:resolved ? symbol : nil)
    begin
      value.public_send(method)
      raise 'Expected sparse query to reject missing RHS'
    rescue NoMethodError => error
      errors << ['query',resolved,method,error.class.name,error.message,snapshot(value)].to_json
    end
  end
end
fixture.fetch('invalid_actions').each_with_index do |entry,index|
  value=code_rule(entry)
  begin
    value.translated_code(context)
    raise 'Expected sparse action to reject missing context'
  rescue NoMethodError => error
    errors << ['action',index,error.class.name,error.message,snapshot(value)].to_json
  end
end
fixture.fetch('grammars').each do |entry|
  grammar=Lrama::Parser.new(entry.fetch('grammar'),'sparse.y').parse
  grammar.send(:resolve_inline_rules);grammar.send(:normalize_rules)
  observations << ['normalized',entry.fetch('name'),grammar.rules.map { |value| snapshot(value) }].to_json
  grammar.send(:collect_symbols);grammar.send(:set_lhs_and_rhs)
  observations << ['resolved',entry.fetch('name'),grammar.rules.map { |value| snapshot(value) }].to_json
  grammar=Lrama::Parser.new(entry.fetch('grammar'),'sparse.y').parse
  grammar.prepare;grammar.validate!
  observations << ['prepared',entry.fetch('name'),grammar.rules.map { |value| snapshot(value) }].to_json
  %w[lalr ielr].each do |algorithm|
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new));engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',entry.fetch('name'),algorithm,graph(engine)].to_json
  end
end
if ARGV.include?('--boundaries')
  puts errors
elsif ARGV.include?('--receipt')
  raise 'Source sparse-rule payload changed' unless observations==File.readlines('spec/fixtures/sparse_rules/oracle.jsonl',chomp:true)
  raise 'Source sparse-rule boundaries changed' unless errors==File.readlines('spec/fixtures/sparse_rules/source-boundaries.jsonl',chomp:true)
  puts({version:1,tests:[{id:'sparse-source',collected:observations.size+errors.size,executed:observations.size+errors.size,passed:observations.size+errors.size,skipped:0}]}.to_json)
else
  puts observations
end
