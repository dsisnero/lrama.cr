require "json"
require "../../src/lrama"

entry = JSON.parse(File.read(ARGV[3]? || "spec/fixtures/vendor/inline_execution.json")).as_a[ARGV[1].to_i]
projection = ARGV[2]? == "c"
file = Lrama::Lexer::GrammarFile.new("inline_execution.y", entry[projection ? "source" : "native"].as_s)
grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
Lrama::Stdlib.merge_into(grammar)
grammar.prepare
grammar.validate!
if value = ENV["VENDOR_UNIT_RULES"]?
  grammar.define["lr.eliminate-unit-rules"] = value
end
if projection
  rows = grammar.rules.reject { |rule| rule.lhs.try(&.name) == "$accept" }.map do |rule|
    code = rule.token_code
    translated = code ? Lrama::Grammar::Code::RuleAction.new(:rule_action, code, rule, grammar).translated_code : nil
    {lhs: rule.lhs.try(&.name), rhs: rule.rhs!.map(&.name), code: translated}
  end
  File.write(ARGV[0], rows.to_json)
  exit
end
states = Lrama::States.new(grammar)
states.compute
File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, "VendorInlineParser",
    error_recovery: entry["recovery"]?.try(&.as_bool) || false).render(output)
  output.puts "counter = VendorInlineCounter.new"
  output.puts "parser = VendorInlineParser.new(counter)"
  output.puts "status = parser.parse(VendorInlineParserLexer.new(#{entry["input"].as_s.inspect}))"
  if entry["reuse"]?.try(&.as_bool)
    output.puts "status |= parser.parse(VendorInlineParserLexer.new(#{entry["input"].as_s.inspect}))"
  end
  output.puts "puts \"ticks=\#{counter.ticks}\""
  output.puts "puts \"status=\#{status}\""
end
