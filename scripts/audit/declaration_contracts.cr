# Native implementation probe; differences are recorded in the parity audit.
require "../../src/lrama"
text = "%token NUM\n%left '+'\n%%\nexpr: expr '+' expr | NUM ;\n%%\n"
file = Lrama::Lexer::GrammarFile.new("audit.y", text)
grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
grammar.prepare
precedence = grammar.precedences.first
puts "precedence.rank_setter=#{precedence.responds_to?(:precedence=)}"
rank = precedence.precedence || raise "Expected a rank in the prepared grammar"
higher = Lrama::Grammar::Precedence.new(precedence: rank + 1)
puts "precedence.order=#{[precedence <=> higher, higher <=> precedence, precedence <=> precedence].inspect}"
puts "precedence.initial=#{precedence.used_by_lalr.inspect}"
states = Lrama::States.new(grammar, Lrama::Tracer.new)
states.compute
puts "precedence.marked=#{precedence.used_by_lalr?}"
uses = precedence.used_by_lalr
raise "Expected LALR usage after conflict resolution" unless uses
uses.clear
puts "precedence.cleared=#{precedence.used_by_lalr?}"
empty = Lrama::Grammar::Precedence.new
puts "precedence.defaults=#{[empty.type, empty.symbol, empty.precedence, empty.s_value, empty.lineno].inspect}"
partial = Lrama::Grammar::Precedence.new(precedence: 1)
puts "precedence.partial=#{[partial.type, partial.symbol, partial.precedence, partial.s_value, partial.lineno].inspect}"
shared = empty
shared.type = :right
shared.symbol = precedence.symbol
shared.precedence = 2
shared.s_value = "PLUS"
shared.lineno = 0
puts "precedence.mutated=#{[empty.type, empty.symbol.same?(precedence.symbol), empty.precedence, empty.s_value, empty.lineno].inspect}"
puts "precedence.ranks=#{[empty <=> partial, partial <=> empty].inspect}"
shared.type = nil
shared.symbol = nil
shared.precedence = nil
shared.s_value = nil
shared.lineno = nil
puts "precedence.reset=#{[empty.type, empty.symbol, empty.precedence, empty.s_value, empty.lineno].inspect}"
puts "precedence.omitted_compare=#{[empty <=> Lrama::Grammar::Precedence.new, empty <=> partial, partial <=> empty].inspect}"
begin
  puts "precedence.omitted_order=#{empty < partial}"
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
rhs.symbols << parameter
rhs.user_code = Lrama::Lexer::Token::UserCode.new("$X", location)
bindings = Lrama::Grammar::Binding.new([parameter] of Lrama::Lexer::Token::Base, [argument] of Lrama::Lexer::Token::Base)
if resolved = rhs.resolve_user_code(bindings)
  puts "reference.binding=#{resolved.references.first.name}"
end
values = [
  Lrama::Grammar::Reference.new(:dollar, 0, 2).value,
  Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "", number: 1).value,
  Lrama::Grammar::Reference.new(:at, 0, 2, number: 0).value,
  Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "expr", number: 1).value,
]
puts "reference.values=#{values.inspect}"
negative = Lrama::Grammar::Counter.new(-2)
puts "counter.sequence=#{Array.new(4) { negative.increment }.inspect}"
counter = Lrama::Grammar::Counter.new(Int32::MAX)
begin
  puts "counter.max=#{counter.increment}"
  puts "counter.next=#{counter.increment}"
rescue OverflowError
  puts "counter.max=OverflowError"
end
