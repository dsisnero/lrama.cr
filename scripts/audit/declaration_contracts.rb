# Current upstream capability/common-contract probe; differences are documented in the upgrade plan.
require_relative "../../lrama/lib/lrama"
text = "%token NUM\n%left '+'\n%%\nexpr: expr '+' expr | NUM ;\n%%\n"
grammar = Lrama::Parser.new(text, "audit.y").parse
grammar.prepare
precedence = grammar.precedences.first
puts "precedence.rank_setter=#{precedence.respond_to?(:precedence=)}"
puts "precedence.s_value_reader=#{precedence.respond_to?(:s_value)}"
puts "precedence.s_value_writer=#{precedence.respond_to?(:s_value=)}"
rank = precedence.precedence
higher = Lrama::Grammar::Precedence.new(type: precedence.type, symbol: precedence.symbol, precedence: rank + 1, lineno: precedence.lineno)
puts "precedence.order=#{[precedence <=> higher, higher <=> precedence, precedence <=> precedence].inspect}"
puts "precedence.initial=#{precedence.used_by_lalr.inspect}"
states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
states.compute
puts "precedence.marked=#{precedence.used_by_lalr?}"
precedence.used_by_lalr.clear
puts "precedence.cleared=#{precedence.used_by_lalr?}"
# Invalid constructors are checked separately by precedence_contracts.py.
current = Lrama::Grammar::Precedence.new(type: :left, symbol: precedence.symbol, precedence: 1, lineno: 1)
shared = current
shared.type = :right
shared.precedence = 2
shared.lineno = 0
puts "precedence.mutated=#{[current.type, current.precedence, current.lineno].inspect}"
shared.precedence = nil
puts "precedence.omitted_compare=#{[current <=> current, current <=> higher, higher <=> current].inspect}"
begin
  puts "precedence.omitted_order=#{current < higher}"
rescue ArgumentError
  puts "precedence.omitted_order=ArgumentError"
end
reference = Lrama::Grammar::Reference.new(type: :dollar, name: "X", first_column: 0, last_column: 2)
other = reference
other.name = "Y"
puts "reference.alias=#{reference.value}"
puts "reference.type_setter=#{reference.respond_to?(:type=)}"
file = Lrama::Lexer::GrammarFile.new("binding.y", "$X")
location = Lrama::Lexer::Location.new(grammar_file: file, first_line: 1, first_column: 0, last_line: 1, last_column: 2)
parameter = Lrama::Lexer::Token::Ident.new(s_value: "X", location: location)
argument = Lrama::Lexer::Token::Ident.new(s_value: "NUM", location: location)
parameter_node = Lrama::Grammar::Node::RuleRhs::Symbol.new(token: parameter, location: location)
argument_node = Lrama::Grammar::Node::RuleRhs::Symbol.new(token: argument, location: location)
rhs = Lrama::Grammar::Parameterized::Rhs.new
rhs.symbols << parameter_node
rhs.action = Lrama::Grammar::Node::RuleRhs::Action.new(code: Lrama::Lexer::Token::UserCode.new(s_value: "$X", location: location), location: location)
bindings = Lrama::Grammar::Binding.new([parameter], [argument_node])
puts "reference.binding=#{rhs.resolve_action(bindings).code.references.first.name}"
puts "binding.resolve_action=#{rhs.respond_to?(:resolve_action)}"
puts "binding.resolve_user_code=#{rhs.respond_to?(:resolve_user_code)}"
values = [
  Lrama::Grammar::Reference.new(type: :dollar).value,
  Lrama::Grammar::Reference.new(type: :dollar, name: "", number: 1).value,
  Lrama::Grammar::Reference.new(type: :at, number: 0).value,
  Lrama::Grammar::Reference.new(type: :dollar, name: "expr", number: 1).value
]
puts "reference.values=#{values.inspect}"
puts "bitmap.positions=#{Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([6, 1, 6, -1])).inspect}"
negative = Lrama::Grammar::Counter.new(-2)
puts "counter.sequence=#{Array.new(4) { negative.increment }.inspect}"
counter = Lrama::Grammar::Counter.new(2_147_483_647)
puts "counter.max=#{counter.increment}"
puts "counter.next=#{counter.increment}"

require "stringio"
identity_grammar = Lrama::Grammar.new(Lrama::Grammar::Counter.new(0), Lrama::Grammar::Counter.new(0), false)
first_symbol = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "SAME", kind: :ident), term: true)
second_symbol = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "SAME", kind: :ident), term: true)
first = Lrama::Grammar::Precedence.new(type: :left, symbol: first_symbol, precedence: 0, lineno: 1)
second = Lrama::Grammar::Precedence.new(type: :left, symbol: second_symbol, precedence: 1, lineno: 2)

identity_grammar.precedences.concat([first, second])
identity_grammar.send(:validate_duplicated_precedence!)
puts "precedence.distinct_symbols=accepted"
first_symbol.id = Lrama::Grammar::Symbol::Id.new(name: "RENAMED", kind: :ident)
identity_grammar.precedences << Lrama::Grammar::Precedence.new(type: :right, symbol: first.symbol, precedence: 2, lineno: 3)
begin
  identity_grammar.send(:validate_duplicated_precedence!)
rescue RuntimeError => error
  puts "precedence.duplicate=#{error.message}"
end
warning_output = StringIO.new
Lrama::Warnings::UselessPrecedence.new(Lrama::Logger.new(warning_output), true).warn(identity_grammar, Lrama::States.new(identity_grammar, Lrama::Tracer.new(Lrama::Logger.new)))
puts "precedence.warnings=#{warning_output.string.inspect}"
