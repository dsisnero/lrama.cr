require "json"
require "./spec_helper"

private def body_lexer(entry : JSON::Any)
  text = entry["prefix"].as_s + entry["body"].as_s + entry["suffix"].as_s
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("body.y", text))
  lexer.next_token unless entry["prefix"].as_s.empty?
  lexer.status = :c_declaration
  lexer.end_symbol = entry["end"].as_s?
  lexer
end

describe "Action-body literal/comment capture" do
  fixture = JSON.parse(File.read("spec/fixtures/action_body_lexing/cases.json"))
  ["common", "native"].each do |group|
    fixture[group].as_a.each do |entry|
      it "captures #{group}: #{entry["name"].as_s}" do
        lexer = body_lexer(entry)
        if error = entry["error"]?
          expect_raises(Exception, error.as_s) { lexer.next_token }
        else
          token = lexer.next_token || raise "Missing body"
          token[0].should eq(:C_DECLARATION)
          token[1].s_value.should eq(entry["expected"].as_s)
          lexer.status = :initial
          following = [] of String
          while after = lexer.next_token
            following << after[0].to_s
          end
          expected = entry["end"].as_s == "\\Z" ? [] of String : entry["end"].as_s == "}" ? ["}", ";", "IDENTIFIER"] : ["%}", "IDENTIFIER"]
          following.should eq(expected)
        end
      end
    end
  end

  ["/#+/", "/[}]/", "/[a-z]{1,3}/", %q("#{literal")].each do |pattern|
    it "preserves embedded lexer DSL pattern syntax: #{pattern}" do
      text = "%token ITEM\n%lexer { token ITEM #{pattern} }\n%%\nstart: ITEM;\n"
      grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("dsl.y", text))).parse
      spec = grammar.lexer_spec || raise "Missing lexer spec"
      expected = pattern.starts_with?('/') ? pattern[1...-1] : pattern
      spec.rules.first.pattern_source.should eq(expected)
    end
  end
end
