require "json"
require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  JSON.parse(File.read("spec/fixtures/rule_builders/execution.json")).as_a.each_with_index do |entry, index|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", entry["native"].as_s))).parse
    original = grammar.rule_builders
    replacement = case entry["mode"].as_s
                  when "select" then [original.first, original.last]
                  when "factory"
                    created = grammar.create_rule_builder(original.first.rule_counter, original.first.midrule_action_counter)
                    created.lhs = original[1].lhs
                    created.lhs_location = original[1].lhs_location
                    original.last.rhs.each { |node| created.add_rhs(node) }
                    created.add_rhs(original[1].action || raise "Missing action")
                    created.complete_input
                    [original.first, created]
                  else [original.first]
                  end
    grammar.rule_builders = replacement
    if entry["mode"].as_s == "parameterized"
      saved = replacement.first
      replacement.clear
      grammar.add_rule_builder(saved)
    end
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    name = "BuilderExecution#{index}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name).render(output)
    output.puts "puts #{entry["mode"].as_s.inspect}"
    output.puts "puts \"status=\" + #{name}.new.parse(#{name}Lexer.new(#{entry["input"].as_s.inspect})).to_s"
  end
end
