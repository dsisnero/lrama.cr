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
  Lrama::Parser.new(text,'metadata.y').parse
end


def raw_actions(grammar)
  grammar.nodes.filter_map do |entry|
    case entry
    when Lrama::Grammar::Node::Rule
      ['rule', entry.id.s_value, entry.rhs.grep(Lrama::Grammar::Node::RuleRhs::Action).map { |item| action(item) }]
    when Lrama::Grammar::Node::ParameterizedRule
      ['parameterized', entry.name, entry.rhs_list.map { |rhs| rhs.grep(Lrama::Grammar::Node::RuleRhs::Action).map { |item| action(item) } }]
    end
  end
end

def references(rule)
  rule.token_code&.references&.map { |ref| [ref.type.to_s, ref.name, ref.number, ref.index, token(ref.ex_tag), ref.first_column, ref.last_column] }
end

observations = []
file = Lrama::Lexer::GrammarFile.new('metadata.y', 'value')
location = Lrama::Lexer::Location.new(grammar_file: file, first_line: 1, first_column: 0, last_line: 1, last_column: 5)
classes = {'Base'=>'value', 'Ident'=>'name', 'Char'=>"'a'", 'Str'=>'"value"', 'Tag'=>'<value>', 'Empty'=>'%empty', 'Int'=>7, 'UserCode'=>'$$ = $1;'}
classes.each do |name, value|
  %w[omitted nil located].each do |mode|
    build = lambda do
      args = mode == 'omitted' ? {} : {location: mode == 'located' ? location : nil}
      args[:s_value] = value unless name == 'Empty'
      Lrama::Lexer::Token.const_get(name).new(**args)
    end
    first, second = build.call, build.call
    initial = [token(first), first.to_s, first.errors.dup, first.loc.equal?(first.location), first == second]
    mutations = [false, true, nil, false, nil, true].map do |new_value|
      returned = first.referred = new_value
      [new_value, returned, first.referred, first == second, first.to_s, first.errors.dup]
    end
    observations << ['metadata',name,mode,initial,mutations].to_json
  end
end
JSON.parse(File.read('spec/fixtures/token_reference_metadata/cases.json')).each do |entry|
  grammar = parse(entry.fetch('grammar'))
  observations << ['parsed',entry.fetch('name'),raw_actions(grammar)].to_json
  grammar.prepare
  observations << ['prepared',entry.fetch('name'),raw_actions(grammar),grammar.rules.map { |item| [rule(item),references(item)] }].to_json
  %w[lalr ielr].each do |algorithm|
    engine=Lrama::States.new(grammar,Lrama::Tracer.new(Lrama::Logger.new))
    engine.compute
    engine.compute_ielr if algorithm=='ielr'
    observations << ['states',entry.fetch('name'),algorithm,graph(engine)].to_json
  end
end
if ARGV.include?('--receipt')
  raise 'Source metadata contracts changed' unless observations == File.readlines('spec/fixtures/token_reference_metadata/oracle.jsonl',chomp:true)
  puts({version:1,tests:[{id:'metadata-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}]}.to_json)
else
  puts observations.join("\n")
end
