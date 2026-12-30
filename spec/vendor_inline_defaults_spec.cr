require "./spec_helper"

private def vendor_implicit_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("implicit.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Inline implicit defaults" do
  it "preserves a named value of a rule without an action" do
    grammar = vendor_implicit_grammar("%token A\n%rule %inline plain(X): X;\n%%\nstart: plain(A)[v] { use($v); };\n")
    grammar.rules.last.translated_code(grammar).to_s.should contain("use((yyvsp[0]))")
  end

  it "shifts later numeric references across a multi-symbol implicit rule" do
    grammar = vendor_implicit_grammar("%token A B\n%rule %inline group(X,Y): X Y;\n%%\nstart: group(A,B) A { use($2); };\n")
    grammar.rules.last.translated_code(grammar).to_s.should contain("use((yyvsp[0]))")
  end

  it "keeps an implicit empty first value instead of returning the following token" do
    grammar = vendor_implicit_grammar("%token A\n%rule %inline vacant(X): %empty;\n%%\nstart: vacant(A) A;\n")
    grammar.rules.last.token_code.try(&.s_value).to_s.should contain("static YYSTYPE yyzero")
  end

  it "rejects a read of an explicit empty inline action with no symbols" do
    expect_raises(Exception, "must assign to $$") do
      vendor_implicit_grammar("%token A\n%rule %inline vacant <Int32>: %empty { };\n%%\nstart: vacant A { use($1); };\n")
    end
  end
end
