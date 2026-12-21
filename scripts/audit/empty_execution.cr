require "json"
require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  JSON.parse(File.read("spec/fixtures/empty_tokens/execution.json")).as_a.each_with_index do |entry, index|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", entry["native"].as_s))).parse
    if entry["mode"].as_s == "factory"
      start, item, blank = grammar.rule_builders[0], grammar.rule_builders[1], grammar.rule_builders[2]
      created = grammar.create_rule_builder(start.rule_counter, start.midrule_action_counter)
      created.lhs = item.lhs
      created.lhs_location = item.lhs_location
      created.add_rhs(Lrama::Lexer::Token::Empty.new(blank.rhs.first.location))
      created.add_rhs(blank.action || raise "Missing blank action")
      created.complete_input
      grammar.rule_builders = [start, created, item]
    end
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    name = "EmptyExecution#{index}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name).render(output)
    output.puts "puts #{entry["name"].as_s.inspect}"
    output.puts "puts \"status=\" + #{name}.new.parse(#{name}Lexer.new(#{entry["input"].as_s.inspect})).to_s"
  end
end
