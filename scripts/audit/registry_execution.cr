require "json"
require "../../src/lrama"

private def registry_execution_parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", text))).parse
end

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  JSON.parse(File.read("spec/fixtures/parameterized_registry/execution.json")).as_a.each_with_index do |entry, index|
    grammar = registry_execution_parse(entry["native"].as_s)
    supplied = registry_execution_parse(entry["native_donor"].as_s).parameterized_rules
    case entry["mode"].as_s
    when "replace" then grammar.parameterized_resolver.rules = supplied
    when "append"  then grammar.add_parameterized_rule(supplied.first)
    when "prepend" then grammar.prepend_parameterized_rules(supplied)
    else                raise "Unknown mode"
    end
    raise "Detached registry" unless grammar.parameterized_rules.same?(grammar.parameterized_resolver.rules)
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    name = "RegistryExecution#{index}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name).render(output)
    output.puts "puts #{entry["name"].as_s.inspect}"
    output.puts "puts \"status=\" + #{name}.new.parse(#{name}Lexer.new(#{entry["input"].as_s.inspect})).to_s"
  end
end
