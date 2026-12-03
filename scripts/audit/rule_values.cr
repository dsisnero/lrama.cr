require "json"
require "../../spec/support/rule_values"

fixture = JSON.parse(File.read("spec/fixtures/rule_values/cases.json"))
fixture["equality"].as_a.each do |entry|
  puts ["equal", entry["name"].as_s, RuleValueCases.equality(entry["name"].as_s)].to_json
end
fixture["display"].as_a.each do |entry|
  puts ["display", entry["name"].as_s, RuleValueCases.display(entry["name"].as_s)].to_json
end

texts = ["%%\nexpr: ;\n%%\n", "%token NUM\n%%\nexpr: NUM;\n%%\n", "%token NUM\n%%\nexpr: %empty | NUM { 1; } NUM;\n%%\n"]
texts.each_with_index do |text, index|
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("rule.y", text))).parse
  grammar.prepare
  puts ["parsed", index, grammar.rules.map { |value| [value.display_name, value.display_name_without_action, value.as_comment, value.with_actions] }].to_json
  [{:rules => true}, {:only_explicit_rules => true}, {:actions => true}].each do |options|
    output = IO::Memory.new
    Lrama::Tracer.new(output, options).trace(grammar)
    puts ["trace", index, options.keys.first.to_s, output.to_s].to_json
  end
end
bad = Lrama::Grammar.new
bad.rules << Lrama::Grammar::Rule.new(lhs: RuleValueCases.symbol("PLUS", true), rhs: [] of Lrama::Grammar::Symbol, lineno: 15)
message = nil
begin
  bad.validate!
rescue error : Exception
  message = error.message
end
raise "Expected invalid terminal LHS" unless message
puts ["diagnostic", message].to_json
