# Native capability/common-contract probe; differences are documented in the upgrade plan.
require "../../src/lrama"
text = "%token NUM\n%left '+'\n%%\nexpr: expr '+' expr | NUM ;\n%%\n"
file = Lrama::Lexer::GrammarFile.new("audit.y", text)
grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
grammar.prepare
precedence = grammar.precedences.first
puts "precedence.rank_setter=#{precedence.responds_to?(:precedence=)}"
puts "precedence.s_value_reader=#{precedence.responds_to?(:s_value)}"
puts "precedence.s_value_writer=#{precedence.responds_to?(:s_value=)}"
rank = precedence.precedence || raise "Expected a rank in the prepared grammar"
higher = Lrama::Grammar::Precedence.new(type: precedence.type, symbol: precedence.symbol, precedence: rank + 1, lineno: precedence.lineno)
puts "precedence.order=#{[precedence <=> higher, higher <=> precedence, precedence <=> precedence].inspect}"
puts "precedence.initial=#{precedence.used_by_lalr.inspect}"
states = Lrama::States.new(grammar, Lrama::Tracer.new)
states.compute
puts "precedence.marked=#{precedence.used_by_lalr?}"
uses = precedence.used_by_lalr
raise "Expected LALR usage after conflict resolution" unless uses
uses.clear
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
reference = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "X")
other = reference
other.name = "Y"
puts "reference.alias=#{reference.value}"
puts "reference.type_setter=#{reference.responds_to?(:type=)}"
location = Lrama::Lexer::Location.new(file, 1, 0, 1, 2)
parameter = Lrama::Lexer::Token::Ident.new("X", location)
argument = Lrama::Lexer::Token::Ident.new("NUM", location)
rhs = Lrama::Grammar::Parameterized::Rhs.new
rhs.symbols << Lrama::Grammar::Node::RuleRhs.symbol(parameter)
rhs.action = Lrama::Grammar::Node::RuleRhs::Action.new(code: Lrama::Lexer::Token::UserCode.new("$X", location), location: location)
bindings = Lrama::Grammar::Binding.new([parameter] of Lrama::Lexer::Token::Base, [Lrama::Grammar::Node::RuleRhs.symbol(argument)] of Lrama::Grammar::Node::RuleRhs::Value)
if resolved = rhs.resolve_action(bindings)
  puts "reference.binding=#{resolved.code.references.first.name}"
end
puts "binding.resolve_action=#{rhs.responds_to?(:resolve_action)}"
puts "binding.resolve_user_code=#{rhs.responds_to?(:resolve_user_code)}"
values = [
  Lrama::Grammar::Reference.new(:dollar, 0, 2).value,
  Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "", number: 1).value,
  Lrama::Grammar::Reference.new(:at, 0, 2, number: 0).value,
  Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "expr", number: 1).value,
]
puts "reference.values=#{values.inspect}"
puts "bitmap.positions=#{Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([6, 1, 6, -1])).inspect}"
negative = Lrama::Grammar::Counter.new(-2)
puts "counter.sequence=#{Array.new(4) { negative.increment }.inspect}"
counter = Lrama::Grammar::Counter.new(Int32::MAX)
puts "counter.max=#{counter.increment}"
puts "counter.next=#{counter.increment}"

identity_grammar = Lrama::Grammar.new
first_symbol = Lrama::Grammar::Symbol.new(Lrama::Lexer::Token::Ident.new("SAME", location), term: true)
second_symbol = Lrama::Grammar::Symbol.new(Lrama::Lexer::Token::Ident.new("SAME", location), term: true)
first = Lrama::Grammar::Precedence.new(type: :left, symbol: first_symbol, precedence: 0, lineno: 1)
second = Lrama::Grammar::Precedence.new(type: :left, symbol: second_symbol, precedence: 1, lineno: 2)

identity_grammar.precedences.concat([first, second])
identity_grammar.validate_duplicated_precedence!
puts "precedence.distinct_symbols=accepted"
first_symbol.id = Lrama::Grammar::Symbol::Id.new(name: "RENAMED", kind: :ident)
identity_grammar.precedences << Lrama::Grammar::Precedence.new(type: :right, symbol: first.symbol, precedence: 2, lineno: 3)
begin
  identity_grammar.validate_duplicated_precedence!
rescue error : Exception
  puts "precedence.duplicate=#{error.message}"
end
warning_output = IO::Memory.new
Lrama::Warnings::UselessPrecedence.new(Lrama::Logger.new(warning_output), true).warn(identity_grammar, Lrama::States.new(identity_grammar))
puts "precedence.warnings=#{warning_output.to_s.inspect}"
