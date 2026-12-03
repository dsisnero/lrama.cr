require "json"
require "./spec_helper"

describe "Lexer directive boundaries" do
  fixture = JSON.parse(File.read("spec/fixtures/lexer_directives/cases.json"))
  %w[shared native].each do |group|
    fixture[group].as_a.each do |entry|
      it entry["name"].as_s do
        lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("directive.y", entry["text"].as_s))
        if expected = entry["first"].as_s?
          lexer.next_token.try(&.[0].to_s).should eq(expected)
        else
          expect_raises(ParseError, "Unexpected token") { lexer.next_token }
        end
      end
    end
  end
end
