require "json"
require "./spec_helper"

describe "Shared declaration syntax errors" do
  cases = JSON.parse(File.read("spec/fixtures/declaration_syntax/cases.json")).as_a
  File.read_lines("spec/fixtures/declaration_syntax/oracle.jsonl").each_with_index do |line, index|
    observation = JSON.parse(line).as_a
    it "matches the full source result for #{observation[0].as_s}" do
      parser = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("syntax.y", cases[index]["source"].as_s)))
      result = observation[1].as_a
      if result[0].as_s == "ok"
        parser.parse.should be_a(Lrama::Grammar)
      else
        expect_raises(Exception, result[1].as_s) { parser.parse }
      end
    end
  end

  it "rejects a bare identifier instead of retaining an ignored native token" do
    text = "stray\n%%\nstart:;\n"
    parser = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("syntax.y", text)))
    expect_raises(ParseError, "syntax.y:1:0: parse error on value 'stray' (IDENTIFIER)\n   1 | stray\n     | ^~~~~\n") { parser.parse }
  end
end
