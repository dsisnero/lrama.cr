require "../../src/lrama"
require "alys"

Alys.setup_from_env
text = "%token NUM\n%left '+'\n%%\nexpr: expr '+' expr | NUM ;\n%%\n"
file = Lrama::Lexer::GrammarFile.new("profile.y", text)
grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
grammar.prepare
grammar.validate!
states = Lrama::States.new(grammar, Lrama::Tracer.new)
states.compute
puts "#{states.states.size} states computed"
