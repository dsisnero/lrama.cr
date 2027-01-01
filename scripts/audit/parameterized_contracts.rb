require 'json'
require File.expand_path('lib/lrama',ARGV.fetch(0,'lrama'))

def site(loc)
  loc && [loc.first_line,loc.first_column,loc.last_line,loc.last_column]
end

def token(value)
  value && [value.class.name.split('::').last,value.s_value,site(value.location)]
end

def action(value)
  value && [token(value.code),value.alias_name,token(value.tag),site(value.location)]
end

def node(value)
  case value
  when Lrama::Grammar::Node::RuleRhs::Symbol
    ['Symbol',token(value.token),value.alias_name,site(value.location)]
  when Lrama::Grammar::Node::RuleRhs::InstantiateRule
    ['InstantiateRule',value.name,value.args.map { |arg| node(arg) },value.alias_name,token(value.lhs_tag),site(value.location)]
  else raise "Unsupported node #{value.class}"
  end
end

def rhs(value)
  [value.symbols.map { |entry| node(entry) },action(value.action),value.precedence_sym&.id&.name]
end

def rule(value)
  [value.name,value.parameters.map { |entry| token(entry) },value.required_parameters_count,token(value.tag),value.inline?,value.to_s,value.rhs.map { |entry| rhs(entry) }]
end

def parse(text)
  Lrama::Parser.new(text,'parameter.y').parse
end

def lowered(grammar)
  grammar.rules.map do |value|
    code = value.token_code
    refs = code && code.references.map { |ref| [ref.type.to_s,ref.name,ref.number,ref.index,ref.ex_tag&.s_value,ref.first_column,ref.last_column] }
    [value._lhs.name,value._rhs.map { |id| [id.name,id.kind.to_s] },site(value._lhs_location),value._rhs_locations&.map { |loc| site(loc) },value.lineno,token(value.lhs_tag),token(code),refs,value.precedence_sym&.id&.name]
  end
end

observations = []
unless ARGV.include?('--parsed')
location = Lrama::Lexer::Location.new(grammar_file:Lrama::Lexer::GrammarFile.new('manual.y','X'),first_line:1,first_column:0,last_line:1,last_column:1)
[0,1,2].each do |count|
  [false,true].each do |inline|
    [false,true].each do |tagged|
      parameters = Array.new(count) { |index| Lrama::Lexer::Token::Ident.new(s_value:"X#{index}",location:location) }
      list = [Lrama::Grammar::Parameterized::Rhs.new]
      tag = tagged ? Lrama::Lexer::Token::Tag.new(s_value:'<value>',location:location) : nil
      value = Lrama::Grammar::Parameterized::Rule.new('wrap',parameters,list,tag:tag,is_inline:inline)
      before = rule(value)
      parameters << Lrama::Lexer::Token::Ident.new(s_value:'Extra',location:location)
      list << Lrama::Grammar::Parameterized::Rhs.new
      observations << ['constructor',count,inline,tagged,before,rule(value),value.parameters.equal?(parameters),value.rhs.equal?(list),value.tag.equal?(tag)].to_json
    end
  end
end
value = Lrama::Grammar::Parameterized::Rhs.new
observations << ['rhs-default',rhs(value)].to_json
symbols = [Lrama::Grammar::Node::RuleRhs::Symbol.new(token:Lrama::Lexer::Token::Ident.new(s_value:'X',location:location),alias_name:'item',location:location)]
raw = Lrama::Lexer::Token::UserCode.new(s_value:'$$ = $item;',location:location)
code = Lrama::Grammar::Node::RuleRhs::Action.new(code:raw,alias_name:'result',tag:Lrama::Lexer::Token::Tag.new(s_value:'<value>',location:location),location:location)
grammar = parse("%token P\n%%\nstart: P;\n")
precedence = grammar.find_symbol_by_s_value!('P')
value.symbols = symbols
value.action = code
value.precedence_sym = precedence
observations << ['rhs-set',rhs(value),value.symbols.equal?(symbols),value.action.equal?(code),value.precedence_sym.equal?(precedence)].to_json
value.symbols = []
value.action = nil
value.precedence_sym = nil
observations << ['rhs-clear',rhs(value)].to_json
end
JSON.parse(File.read('spec/fixtures/parameterized_contracts/cases.json')).each do |entry|
  grammar = parse(entry.fetch('source'))
  records = grammar.parameterized_rules
  before = records.map { |value| rule(value) }
  stamps = records.map(&:object_id)
  sharing = records.zip(grammar.nodes.grep(Lrama::Grammar::Node::ParameterizedRule)).map { |value,declaration| [value.parameters.equal?(declaration.parameters),value.tag.equal?(declaration.tag),value.rhs.zip(declaration.rhs_list).map { |part,nodes| [part.symbols.map(&:object_id) == nodes.select { |node| node.is_a?(Lrama::Grammar::Node::RuleRhs::Symbol) || node.is_a?(Lrama::Grammar::Node::RuleRhs::InstantiateRule) }.map(&:object_id),part.action.equal?(nodes.grep(Lrama::Grammar::Node::RuleRhs::Action).last)] }] }
  result = begin grammar.prepare; ['ok',lowered(grammar)]; rescue => error; raise if error.is_a?(NoMethodError); ['error',error.message]; end
  observations << ['parsed',entry.fetch('name'),before,records.map { |value| rule(value) },stamps == records.map(&:object_id),sharing,result].to_json
end
if ARGV.include?('--receipt')
  abort 'Source parameterized contracts changed' unless observations == File.readlines('spec/fixtures/parameterized_contracts/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1,tests:[{id:'parameterized-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
