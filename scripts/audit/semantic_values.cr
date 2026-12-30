require "json"
require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  output.puts File.read("spec/fixtures/semantic_values/support.cr")
  JSON.parse(File.read("spec/fixtures/semantic_values/execution.json")).as_a.each do |entry|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("semantic.y", entry["native"].as_s))).parse
    grammar.prepare
    grammar.validate!
    if value = ENV["VENDOR_UNIT_RULES"]?
      grammar.define["lr.eliminate-unit-rules"] = value
    end
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr if ARGV.includes?("--ielr")
    name = entry["class_name"].as_s
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name, error_recovery: entry["recovery"].as_bool, cst: entry["cst"].as_bool).render(output)
    output.puts "puts #{entry["name"].as_s.inspect}"
    output.puts "seed = SVNode.number(7)"
    output.puts "parser = #{name}.new#{entry["params"].as_bool ? "(seed, 2)" : ""}"
    lexer = if entry["manual"].as_bool
              "SVObjectLexer(#{name}SemanticTypes::Value).new(#{entry["input"].as_s.inspect}, #{name}::YYSYMBOL_NUM)"
            else
              "#{name}Lexer.new(#{entry["input"].as_s.inspect}#{entry["params"].as_bool ? ", 2" : ""})"
            end
    output.puts "lexer = #{lexer}"
    output.puts "puts \"status=\" + parser.parse(lexer).to_s"
    output.puts entry["driver"].as_s
    if entry["cst"].as_bool
      output.puts "raise \"CST failed\" unless parser.parse_with_cst(#{lexer}, #{entry["input"].as_s.inspect})[0] == 0"
    end
  end
end
