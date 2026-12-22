require "./spec_helper"

describe "Integer-valued grammar tokens" do
  it "stores the integer source value and retains a supplied location" do
    file = Lrama::Lexer::GrammarFile.new("integer.y", "7")
    site = Lrama::Lexer::Location.new(file, 1, 0, 1, 1)
    token = Lrama::Lexer::Token::Int.new(7, site)
    token.s_value.should eq(7)
    token.s_value.should be_a(Int32)
    token.location!.same?(site).should be_true
    token.to_s.should eq("value: `7`, location: #{site}")
  end

  it "accepts omitted and explicit nil sites with signed integer values" do
    token = Lrama::Lexer::Token::Int.new(-7)
    token.s_value.should eq(-7)
    token.location.should be_nil
    token.loc.should be_nil
    token.should eq(Lrama::Lexer::Token::Int.new(-7, location: nil))
    token.to_s.should eq("value: `-7`, location: ")
  end

  it "retains wide integer values while checking the native bounded reader" do
    integer = "9223372036854775808".to_big_i
    token = Lrama::Lexer::Token::Int.new(integer)
    token.s_value.should eq(integer)
    token.s_value.should be_a(BigInt)
    token.location.should be_nil
    expect_raises(OverflowError) { token.value }
  end

  it "preserves an unsigned primitive without narrowing it through Int64" do
    token = Lrama::Lexer::Token::Int.new(UInt64::MAX)
    token.s_value.should eq(UInt64::MAX.to_big_i)
    token.location.should be_nil
    expect_raises(OverflowError) { token.value }
  end

  it "decodes decimal and octal lexer text into integer source values" do
    lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("integer.y", "010 12 9223372036854775808"))
    octal = (lexer.next_token || raise "Missing octal")[1].as(Lrama::Lexer::Token::Int)
    octal.s_value.should eq(8)
    octal.s_value.should_not be_a(String)
    decimal = (lexer.next_token || raise "Missing decimal")[1].as(Lrama::Lexer::Token::Int)
    decimal.s_value.should eq(12)
    wide = (lexer.next_token || raise "Missing wide")[1].as(Lrama::Lexer::Token::Int)
    wide.s_value.should eq("9223372036854775808".to_big_i)
    wide.location!.first_column.should eq(7)
  end

  it "preserves the native String adapter without equating it to integer storage" do
    site = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("integer.y", "010"), 1, 0, 1, 3)
    legacy = Lrama::Lexer::Token::Int.new("010", site)
    integer = Lrama::Lexer::Token::Int.new(8, site)
    legacy.s_value.should eq("010")
    legacy.value.should eq(8)
    legacy.text_value.should eq("010")
    legacy.should_not eq(integer)
    expect_raises(Exception, "Token does not contain text") { integer.text_value }
  end

  it "rejects invalid octal lexer digits before exposing a token" do
    lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("integer.y", "08"))
    expect_raises(ArgumentError, "invalid value for Integer(): \"08\"") { lexer.next_token }
  end

  it "feeds decoded integer values to numeric declaration consumers" do
    text = "%expect 010\n%token NUM 0401\n%%\nstart: NUM;\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("integer.y", text))).parse
    grammar.expect.should eq(8)
    grammar.prepare
    grammar.find_symbol_by_s_value!("NUM").token_id.should eq(257)
  end

  it "reports the decoded value and original span for a misplaced integer" do
    text = "010\n%%\nstart:;\n"
    parser = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("numeric.y", text)))
    expect_raises(ParseError, "numeric.y:1:0: parse error on value 8 (INTEGER)\n   1 | 010\n     | ^~~\n") { parser.parse }
  end

  it "retains the source diagnostic for a non-integer expect argument" do
    text = "%expect NUM\n%%\nstart:;\n"
    parser = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("numeric.y", text)))
    expect_raises(ParseError, "numeric.y:1:8: parse error on value 'NUM' (IDENTIFIER)\n   1 | %expect NUM\n     |         ^~~\n") { parser.parse }
  end

  it "preserves string identity on a numeric-coded alias during lowering" do
    text = "%token NUM 0012 \"digit\"\n%%\nstart: \"digit\";\n"
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("numeric.y", text))).parse
    grammar.prepare
    grammar.rules.last._rhs!.first.kind.should eq(:string)
    grammar.rules.last.rhs!.first.name.should eq("NUM")
    grammar.rules.last.rhs!.first.token_id.should eq(10)
  end
end
