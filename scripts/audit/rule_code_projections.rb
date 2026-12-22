require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(0,'lrama'))

def site(loc)
  loc && [loc.first_line,loc.first_column,loc.last_line,loc.last_column]
end

def token(value)
  value && [value.class.name.split('::').last,value.s_value,site(value.location),value.referred]
end

def action(value)
  value && [token(value.code),value.alias_name,token(value.tag),site(value.location)]
end

def rule(value)
  [value.id, value._lhs&.name, site(value._lhs_location), value._rhs.map { |id| [id.name,id.kind.to_s] }, value._rhs_locations&.map { |loc| site(loc) },
   value.lhs.number, value.lhs.name, value.rhs.map { |sym| [sym.number,sym.name] }, token(value.lhs_tag), token(value.token_code),
   value.position_in_original_rule_rhs, value.nullable, value.precedence_sym&.number, value.lineno, value.original_rule&.id]
end

def graph(engine)
  engine.states.map { |state| [state.id, state.kernels.map { |item| [item.rule.id,item.position] }, state.closure.map { |item| [item.rule.id,item.position] },
    state.transitions.map { |transition| [transition.next_sym.number,transition.to_state.id] }, state.reduces.map { |reduce| [reduce.rule.id,reduce.look_ahead&.map(&:number)] }, state.default_reduction_rule&.id] }
end

def parse(text)
  Lrama::Parser.new(text,'projection.y').parse
end


require 'stringio'
require 'rexml/document'
require 'railroad_diagrams'

def refs(rule)
  rule.token_code&.references&.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,token(ref.ex_tag),ref.first_column,ref.last_column] }
end

def translate(callable, errors, key)
  ['ok', callable.call]
rescue StandardError, NotImplementedError => error
  errors << [key,error.class.name,error.message]
  ['error',error.message]
end

def svg_for(projection)
  output = ''
  RailroadDiagrams::Diagram.new(projection).write_svg(->(text) { output << text })
  output
end

def svg_nodes(svg)
  document = REXML::Document.new(svg)
  REXML::XPath.match(document,'//g[@class]').filter_map do |item|
    classes = item.attributes['class'].split
    kind = classes.include?('terminal') ? 'terminal' : classes.include?('non-terminal') ? 'non-terminal' : nil
    [kind,REXML::XPath.first(item,'.//text')&.text] if kind
  end
end

def query(grammar,value,errors,key,render)
  before = [rule(value),refs(value)].to_json
  result = translate(-> { value.translated_code(grammar) },errors,key)
  code = value.token_code
  action = code && Lrama::Grammar::Code::RuleAction.new(type: :rule_action,token_code: code,rule: value,grammar: grammar)
  delegates = action && [action.class.name,action.type.to_s,action.s_value,action.line,action.column,action.token_code.equal?(code),action.references.equal?(code.references),action == Lrama::Grammar::Code::RuleAction.new(type: :rule_action,token_code: code,rule: value,grammar: grammar), action == Lrama::Grammar::Code::RuleAction.new(type: :other,token_code: code,rule: value,grammar: grammar)]
  projected = value.to_diagrams
  [rule(value),refs(value),value.display_name,value.display_name_without_action,value.as_comment,value.with_actions,value.empty_rule?,value.initial_rule?,value.contains_at_reference?,result,delegates,projected.to_s,projected.child_nodes.map(&:to_s),render ? svg_nodes(svg_for(projected)) : nil,before == [rule(value),refs(value)].to_json]
end

observations,errors,backends = [],[],[]
JSON.parse(File.read('spec/fixtures/rule_code_projections/cases.json')).each do |entry|
  grammar = parse(entry.fetch('grammar'))
  grammar.prepare
  name=entry.fetch('name')
  observations << ['rules',name,'prepared',grammar.rules.map { |value| query(grammar,value,errors,[name,'prepared',value.id],entry['svg']) }].to_json
  if entry['svg']
    grammar.rules.each { |value| projection=value.to_diagrams;backends << [name,value.id,projection.class.name,projection.child_nodes.map { |item| item.class.name },projection.to_s,svg_for(projection)] }
  end
  %w[lalr ielr].each do |algorithm|
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
    engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',name,algorithm,graph(engine)].to_json
    observations << ['rules',name,algorithm,grammar.rules.map { |value| query(grammar,value,errors,[name,algorithm,value.id],entry['svg']) }].to_json
  end
end
context=parse("%union { int value; }\n%token NUM\n%%\nstart: NUM { $1; };\n")
context.prepare
value=context.rules.last
code=Lrama::Grammar::Code::RuleAction.new(type: :rule_action,token_code: value.token_code,rule: value,grammar: context)
observations << ['context','union',translate(-> { code.translated_code },errors,['context','union'])].to_json
context.union=nil
observations << ['context','removed',translate(-> { code.translated_code },errors,['context','removed'])].to_json
value=context.rules.last
projection=value.to_diagrams
original=value.rhs
value.rhs=[]
observations << ['diagram-replacement',projection.to_s,projection.child_nodes.map(&:to_s),value.to_diagrams.to_s].to_json
value.rhs=original
class RuleProjectionOverride < Lrama::Grammar::Rule
  def to_diagrams
    RailroadDiagrams::Sequence.new(RailroadDiagrams::Terminal.new('CUSTOM'))
  end
end
lhs=Lrama::Grammar::Symbol.new(id:Lrama::Grammar::Symbol::Id.new(name:'start',kind: :ident),term:false)
rhs=Lrama::Grammar::Symbol.new(id:Lrama::Grammar::Symbol::Id.new(name:'NUM',kind: :ident),term:true)
value=RuleProjectionOverride.new(lhs:lhs,rhs:[rhs])
view=Struct.new(:rules).new([value])
original=value.rhs
sections=Lrama::Diagram.new(out:StringIO.new,grammar:view).linked_sections.map { |section| [section[:name],section[:id],svg_nodes(section[:svg]),section[:referenced_by]] }
observations << ['diagram-override',sections,value.display_name,value.rhs.map(&:name),value.rhs.equal?(original)].to_json
if ARGV.include?('--exceptions')
  puts errors.map(&:to_json).join("\n")
elsif ARGV.include?('--backend')
  puts backends.map(&:to_json).join("\n")
elsif ARGV.include?('--receipt')
  raise 'Source rule projections changed' unless observations == File.readlines('spec/fixtures/rule_code_projections/oracle.jsonl',chomp:true)
  raise 'Source exception boundary changed' unless errors.map(&:to_json) == File.readlines('spec/fixtures/rule_code_projections/source-exceptions.jsonl',chomp:true)
  raise 'Source renderer boundary changed' unless backends.map(&:to_json) == File.readlines('spec/fixtures/rule_code_projections/source-backend.jsonl',chomp:true)
  puts({version:1,tests:[{id:'rule-projection-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}]}.to_json)
else
  puts observations.join("\n")
end
