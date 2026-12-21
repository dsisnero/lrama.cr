require "./spec_helper"

describe "Token reference metadata" do
  it "retains the source nil initial reference value" do
    token = Lrama::Lexer::Token::Base.new("value")
    token.referred.should be_nil
  end

  it "shares nullable mutation across token classes without changing values or equality" do
    tokens = [Lrama::Lexer::Token::Base.new("value"),
              Lrama::Lexer::Token::Ident.new("name"),
              Lrama::Lexer::Token::Char.new("'a'"),
              Lrama::Lexer::Token::Str.new("\"value\""),
              Lrama::Lexer::Token::Tag.new("<value>"),
              Lrama::Lexer::Token::Empty.new,
              Lrama::Lexer::Token::Int.new(7),
              Lrama::Lexer::Token::UserCode.new("$$ = $1;")] of Lrama::Lexer::Token::Base
    tokens.each do |token|
      token.referred.should be_nil
      token.referred?.should be_false
      display = token.to_s
      [false, true, nil, false, nil, true].each do |value|
        (token.referred = value).should eq(value)
        token.referred.should eq(value)
        token.referred?.should eq(!!value)
        token.to_s.should eq(display)
        token.errors.should be_empty
      end
    end
    first = Lrama::Lexer::Token::Ident.new("same")
    second = Lrama::Lexer::Token::Ident.new("same")
    first.referred = true
    first.should eq(second)
  end

  {"unused" => {"$1", nil, "$@1"}, "numeric" => {"$2", true, "@1"}, "named" => {"$mid", true, "@1"}, "location" => {"@2", nil, "$@1"}}.each do |name, entry|
    it "preserves #{name} midrule marking and synthetic names" do
      text = "%token NUM\n%%\nstart: NUM { $$ = $1; }[mid] NUM { #{entry[0]}; };\n"
      grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("metadata.y", text))).parse
      grammar.prepare
      midrule = grammar.rules.find { |rule| !rule.position_in_original_rule_rhs.nil? } || raise "Missing midrule"
      code = midrule.token_code || raise "Missing midrule action"
      code.referred.should eq(entry[1])
      midrule._lhs.try(&.name).should eq(entry[2])
    end
  end
end
