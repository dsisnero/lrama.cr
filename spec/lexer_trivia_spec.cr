require "json"
require "./spec_helper"

class TriviaNoRestScanner < StringScanner
  def rest : String
    raise "Lookahead materialized remaining input"
  end
end

class Lrama::Lexer
  def spec_forbid_trivia_rest
    @scanner = TriviaNoRestScanner.new(@grammar_file.text)
  end
end

private def trivia_lexer(text : String)
  Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("trivia.y", text))
end

describe "Lexer trivia and rule lookahead" do
  fixture = JSON.parse(File.read("spec/fixtures/lexer_trivia/cases.json"))
  fixture["lexical"].as_a.each do |entry|
    next if entry["malformed"]?
    it "preserves classifier and non-consuming lookahead: #{entry["name"].as_s}" do
      lexer = trivia_lexer(entry["text"].as_s)
      token = lexer.next_token
      token.try(&.[0].to_s).should eq(entry["first"].as_s?)
      while lexer.next_token
      end
    end
  end

  fixture["parsed"].as_a.each do |entry|
    it "constructs a rule from a commented LHS: #{entry["name"].as_s}" do
      grammar = Lrama::GrammarParser.new(trivia_lexer(entry["text"].as_s)).parse
      grammar.rule_builders.size.should eq(1)
      grammar.rule_builders.first.lhs.try(&.name).should eq("expr")
    end
  end

  it "does not materialize the remaining input during lookahead" do
    lexer = trivia_lexer("rule: TOKEN;\n" * 1000)
    lexer.spec_forbid_trivia_rest
    lexer.next_token.try(&.[0]).should eq(:IDENT_COLON)
  end

  it "bounds malformed grammar comments with a subprocess timeout" do
    if ENV["LRAMA_TRIVIA_TIMEOUT_CHILD"]? == "1"
      fixture["lexical"].as_a.each do |entry|
        next unless entry["malformed"]?
        lexer = trivia_lexer(entry["text"].as_s)
        expect_raises(ParseError, "Unterminated comment") do
          while lexer.next_token
          end
        end
      end
    else
      executable = Process.executable_path || raise "Cannot locate spec executable"
      output = IO::Memory.new
      status = Process.run("python3", ["scripts/audit/trivia_timeout.py", executable, "--example", "bounds malformed grammar comments with a subprocess timeout"], env: {"LRAMA_TRIVIA_TIMEOUT_CHILD" => "1"}, output: output, error: output)
      status.success?.should be_true, output.to_s
    end
  end
end
