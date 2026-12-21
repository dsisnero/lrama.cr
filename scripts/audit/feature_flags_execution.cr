require "json"
require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  JSON.parse(File.read("spec/fixtures/feature_flags/execution.json")).as_a.each_with_index do |entry, index|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", entry["native"].as_s)), entry["constructor"].as_bool).parse
    grammar.prepare
    raise "Wrong location state" unless grammar.locations == entry["locations"].as_bool
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    name = "FlagExecution#{index}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name).render(output)
    output.puts "puts #{entry["name"].as_s.inspect}"
    output.puts "parser#{index} = #{name}.new"
    output.puts "puts \"locations=\" + parser#{index}.has_locations?.to_s"
    output.puts "puts \"status=\" + parser#{index}.parse(#{name}Lexer.new(\"4\")).to_s"
  end
end
