# Generate the maintained ordinary .y scenarios with the selected implementation.
# C6 copies this driver into its immutable baseline checkout, changing only require.
require "../../src/lrama"
require "json"

cases, path, lr_type, lac = ARGV
File.open(path, "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  output.puts "actual_backend = {% if flag?(:use_logos_generated_lexer) %} \"logos\" {% else %} \"default\" {% end %}"
  output.puts "raise \"Wrong generated backend\" unless ARGV.shift? == actual_backend"
  JSON.parse(File.read(cases)).as_a.each_with_index do |entry, index|
    source = entry["source"].as_s
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", source))).parse
    grammar.define["parse.lac"] = lac
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr if lr_type == "ielr"
    name = "Execution#{index}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name, entry["recovery"]?.try(&.as_bool) || false).render(output)
    unless ARGV.includes?("--baseline")
      output.puts "raise \"Wrong LAC mode\" unless #{name}::LAC_ENABLED == #{lac == "full"}"
    end
    if entry["error_event"]?.try(&.as_bool)
      output.puts "class #{name}"
      output.puts "  protected def on_error(token : Lrama::Runtime::Token)"
      output.puts "    puts \"error\""
      output.puts "  end"
      output.puts "end"
    end
    output.puts "puts #{entry["name"].as_s.inspect}"
    output.puts "parser#{index} = #{name}.new(#{entry["params"]?.try(&.as_s) || ""})"
    entry["inputs"].as_a.each do |input|
      output.puts "puts \"input=\" + #{input.as_s.inspect}.inspect"
      lexargs = entry["lexargs"]?.try(&.as_s.gsub("{index}", index.to_s))
      output.puts "lexer#{index} = #{name}Lexer.new(#{input.as_s.inspect}#{lexargs ? ", #{lexargs}" : ""})"
      if entry["probe_lexer"]?.try(&.as_bool)
        output.puts "puts \"shared=\" + lexer#{index}.shared.same?(parser#{index}.shared).to_s + \":\" + lexer#{index}.label"
      end
      output.puts "puts \"status=\" + parser#{index}.parse(lexer#{index}).to_s"
      output.puts "puts \"diagnostics=\" + parser#{index}.diagnostics.size.to_s"
    end
  end
end
