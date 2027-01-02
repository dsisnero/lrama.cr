require "json"
require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  output.puts "{% if flag?(:use_logos_generated_lexer) %}\nrequire \"logos\"\n{% end %}"
  JSON.parse(File.read(ARGV[1]? || "spec/fixtures/vendor/analysis/execution.json")).as_a.each_with_index do |entry, index|
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("analysis.y", entry["native"].as_s))).parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr if grammar.ielr_defined?
    states.states.each(&.reduces.reverse!) if entry["shuffled"]?.try(&.as_bool)
    name = "VendorAnalysisParser#{index}"
    output.puts "module VendorAnalysisCase#{index}"
    generated = IO::Memory.new
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name, error_recovery: entry["recovery"]?.try(&.as_bool) || false).render(generated)
    generated.to_s.each_line do |line|
      next if line.strip == "require \"logos\""
      output.puts line
    end
    output.puts "parser#{index} = #{name}.new"
    entry["inputs"].as_a.each do |input|
      output.puts "puts parser#{index}.parse(#{name}Lexer.new(#{input.as_s.inspect}))"
    end
    output.puts "end"
  end
end
