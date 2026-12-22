require "json"
require "../../src/lrama"

entry = JSON.parse(File.read("spec/fixtures/rule_code_projections/c_execution.json")).as_a[ARGV[1].to_i]
grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("execution.y", entry["grammar"].as_s))).parse
grammar.prepare
rule = entry["midrule"].as_bool ? grammar.rules.find { |value| !value.position_in_original_rule_rhs.nil? } : grammar.rules.last
rule = rule || raise "Missing projection rule"
union = entry["union"].as_bool
member = union ? ".value" : ""
text = File.read("spec/fixtures/rule_code_projections/c_driver.c")
values = {"VALUE_TYPE" => union ? "typedef union { int value; int other; } Value;" : "typedef int Value;", "INITIALIZE" => "values[i]#{member} = 7;", "ZERO" => "yyval#{member} = 0;", "ASSIGN" => entry["values"].as_a.map_with_index { |value, index| "yyvsp[#{index - entry["values"].as_a.size + 1}]#{member} = #{value.as_i};" }.join('\n'), "ACTION" => rule.translated_code(grammar) || raise("Missing action"), "NAME" => entry["name"].as_s, "RESULT" => "yyval#{member}"}
values.each { |key, value| text = text.gsub("@#{key}@", value) }
File.write(ARGV[0], text)
