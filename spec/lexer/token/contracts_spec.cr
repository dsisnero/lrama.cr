require "../../spec_helper"

private def token_contract_location
  Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("token.y", "  name"), 1, 2, 1, 6)
end

describe Lrama::Lexer::Token::Base do
  it "shares its location through loc and delegates all coordinates" do
    location = token_contract_location
    token = Lrama::Lexer::Token::Ident.new("name", location)
    token.loc.same?(location).should be_true
    {token.line, token.column, token.first_line, token.first_column, token.last_line, token.last_column}.should eq({1, 2, 1, 2, 1, 6})
  end

  it "writes the complete value and location through every display entrypoint" do
    token = Lrama::Lexer::Token::Ident.new("name", token_contract_location)
    expected = "value: `name`, location: token.y (1,2)-(1,6)"
    token.to_s.should eq(expected)
    "#{token}".should eq(expected)
    String.build { |io| io << token }.should eq(expected)
    String.build { |io| token.to_s(io) }.should eq(expected)
  end

  it "keeps native String and Boolean metadata contracts" do
    token = Lrama::Lexer::Token::Int.new("0012", token_contract_location)
    token.s_value.should eq("0012")
    token.value.should eq(10)
    token.referred?.should be_false
    token.referred = true
    token.referred?.should be_true
    token.alias_name = "alias"
    token.referred_by?("alias").should be_true
    token.referred_by?("0012").should be_true
    token.referred_by?("other").should be_false
    token.validate.should be_true
  end
end

describe Lrama::Lexer::Token::Int do
  it "interprets leading zero as octal and rejects invalid digits eagerly" do
    {"0" => 0, "00" => 0, "007" => 7, "010" => 8, "012" => 10, "12" => 12}.each do |text, value|
      Lrama::Lexer::Token::Int.new(text, token_contract_location).value.should eq(value)
    end
    ["08", "09", "0019"].each do |text|
      expect_raises(ArgumentError, "invalid value for Integer(): #{text.inspect}") do
        Lrama::Lexer::Token::Int.new(text, token_contract_location)
      end
    end
    expect_raises(ArgumentError) do
      Lrama::Lexer::Token::Int.new("2147483648", token_contract_location)
    end
  end
end

describe Lrama::Lexer::Token::Tag do
  it "matches source slicing for malformed and Unicode tag strings" do
    {"<x>" => "x", "<>" => "", "<" => "", "x" => "", "ab" => "", "abc" => "b", "<é>" => "é"}.each do |text, member|
      Lrama::Lexer::Token::Tag.new(text, token_contract_location).member.should eq(member)
    end
    expect_raises(Exception, "Unexpected Tag format ()") do
      Lrama::Lexer::Token::Tag.new("", token_contract_location).member
    end
  end
end

describe Lrama::Lexer::Token::Char do
  it "accumulates validation errors on the same public array without clearing them" do
    token = Lrama::Lexer::Token::Char.new("'é'", token_contract_location)
    errors = token.errors
    2.times { token.validate }
    token.errors.same?(errors).should be_true
    errors.should eq(Array.new(2, "Invalid character: `'é'`. Only ASCII characters are allowed."))
    ascii = Lrama::Lexer::Token::Char.new("'a'", token_contract_location)
    ascii.validate.should be_nil
    ascii.errors.should be_empty
  end
end
