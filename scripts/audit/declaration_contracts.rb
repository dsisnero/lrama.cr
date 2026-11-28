# Reference implementation probe; run from the repository root.
require_relative "../../lrama/lib/lrama"
text = "%token NUM\n%left '+'\n%%\nexpr: expr '+' expr | NUM ;\n%%\n"
grammar = Lrama::Parser.new(text, "audit.y").parse
grammar.prepare
precedence = grammar.precedences.first
puts "precedence.rank_setter=#{precedence.respond_to?(:precedence=)}"
higher = Lrama::Grammar::Precedence.new(precedence: precedence.precedence + 1)
puts "precedence.order=#{[precedence <=> higher, higher <=> precedence, precedence <=> precedence].inspect}"
puts "precedence.initial=#{precedence.used_by_lalr.inspect}"
states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
states.compute
puts "precedence.marked=#{precedence.used_by_lalr?}"
precedence.used_by_lalr.clear
puts "precedence.cleared=#{precedence.used_by_lalr?}"
reference = Lrama::Grammar::Reference.new(type: :dollar, name: "X", first_column: 0, last_column: 2)
other = reference
other.name = "Y"
puts "reference.alias=#{reference.value}"
puts "reference.type_setter=#{reference.respond_to?(:type=)}"
parameter = Lrama::Lexer::Token::Ident.new(s_value: "X")
argument = Lrama::Lexer::Token::Ident.new(s_value: "NUM")
rhs = Lrama::Grammar::Parameterized::Rhs.new
rhs.symbols << parameter
rhs.user_code = Lrama::Lexer::Token::UserCode.new(s_value: "$X")
bindings = Lrama::Grammar::Binding.new([parameter], [argument])
puts "reference.binding=#{rhs.resolve_user_code(bindings).references.first.name}"
values = [
  Lrama::Grammar::Reference.new(type: :dollar).value,
  Lrama::Grammar::Reference.new(type: :dollar, name: "", number: 1).value,
  Lrama::Grammar::Reference.new(type: :at, number: 0).value,
  Lrama::Grammar::Reference.new(type: :dollar, name: "expr", number: 1).value
]
puts "reference.values=#{values.inspect}"
negative = Lrama::Grammar::Counter.new(-2)
puts "counter.sequence=#{Array.new(4) { negative.increment }.inspect}"
counter = Lrama::Grammar::Counter.new(2_147_483_647)
puts "counter.max=#{counter.increment}"
puts "counter.next=#{counter.increment}"
