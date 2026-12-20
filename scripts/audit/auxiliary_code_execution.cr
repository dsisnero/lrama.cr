require "../../src/lrama"

grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("aux.y", File.read("spec/fixtures/auxiliary_code/native.y")))).parse
grammar.prepare
states = Lrama::States.new(grammar)
states.compute
generator = Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables)
# Change both fields after the consumer is constructed, before its render call.
grammar.aux.prologue = File.read("spec/fixtures/auxiliary_code/updated-native-prologue.txt")
grammar.aux.epilogue = File.read("spec/fixtures/auxiliary_code/updated-native-epilogue.txt")
File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  generator.render(output)
end
