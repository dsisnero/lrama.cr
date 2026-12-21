require "json"
require "./spec_helper"

private def quoting_code(text : String)
  file = Lrama::Lexer::GrammarFile.new("action.y", text)
  Lrama::Lexer::Token::UserCode.new(text, Lrama::Lexer::Location.new(file, 1, 0, 1, text.size))
end

describe "Action reference quoted text and comments" do
  fixture = JSON.parse(File.read("spec/fixtures/action_reference_quoting/cases.json"))
  ["common", "native"].each do |group|
    fixture[group].as_a.each_with_index do |entry, index|
      it "selects references in #{group} case #{index}" do
        text = entry["text"].as_s
        code = quoting_code(text)
        refs = code.references
        refs.map { |ref| text[ref.first_column...ref.last_column] }.should eq(entry["lexemes"].as_a.map(&.as_s))
        code.references.same?(refs).should be_true
      end
    end
  end

  it "preserves multibyte text when translating character-indexed C-style references" do
    text = "%token <i> NUM\n%type <i> start\n%%\nstart: NUM { /* é🙂 */ $$ = $1; };\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("unicode.y", text))).parse
    grammar.prepare
    rule = grammar.rules.last
    code = rule.token_code || raise "Missing action"
    translated = Lrama::Grammar::Code::RuleAction.new(:rule_action, code, rule).translated_code
    translated.should eq(" /* é🙂 */ (yyval.i) = (yyvsp[0].i); ")
  end

  it "captures nested action bodies through their outer closing delimiter" do
    ["{ $1; }", "{ $1; { $2; } }"].each do |body|
      lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("nested.y", body + "};"))
      lexer.status = :c_declaration
      lexer.end_symbol = "}"
      token = lexer.next_token || raise "Missing action"
      token[1].s_value.should eq(body)
      token[1].location!.last_column.should eq(body.size)
      lexer.status = :initial
      lexer.next_token.try(&.[0]).should eq("}")
      lexer.next_token.try(&.[0]).should eq(";")
    end
  end
end
