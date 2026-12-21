require "json"
require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  JSON.parse(File.read("spec/fixtures/normalized_rules/execution.json")).as_a.each_with_index do |entry, index|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", entry["native"].as_s))).parse
    grammar.prepare
    grammar.validate!
    grammar.rules = grammar.rules.dup
    grammar.sym_to_rules = grammar.sym_to_rules.transform_values(&.dup)
    if entry["name"].as_s == "index-only"
      lhs = grammar.rules.last.lhs || raise "Missing LHS"
      grammar.sym_to_rules[lhs.number || raise "Missing number"] = [grammar.rules.last]
    elsif entry["name"].as_s == "replace-action"
      cloned = grammar.rules[-2].dup
      cloned.token_code = grammar.rules.last.token_code
      grammar.rules[-2] = cloned
      grammar.sym_to_rules = {} of Int32 => Array(Lrama::Grammar::Rule)
      grammar.fill_sym_to_rules
    end
    states = Lrama::States.new(grammar)
    states.compute
    name = "NormalizedExecution#{index}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name).render(output)
    output.puts "puts #{entry["name"].as_s.inspect}"
    output.puts "puts \"status=\" + #{name}.new.parse(#{name}Lexer.new(#{entry["input"].as_s.inspect})).to_s"
  end
end
