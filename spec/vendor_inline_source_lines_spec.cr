require "./spec_helper"

private def vendor_source_line_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("lines.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Inline C source directives" do
  it "enters the helper line and returns to the caller's action" do
    grammar = vendor_source_line_grammar("%token NUM\n\n%rule %inline tick(X): X { $$ = $1 + 1; };\n%%\nstart: tick(NUM) { use($1); };\n")
    code = grammar.rules.last.translated_code(grammar).to_s
    code.should contain("\n#line 3\n")
    code.should contain("\n#line 5\n")
  end

  it "retains call-site provenance while locating a saved helper body" do
    grammar = vendor_source_line_grammar("%token NUM\n\n%rule %inline tick(X): X { $$ = $1 + 1; };\n%%\nstart: tick(NUM)\n { use($1); } NUM;\n")
    saved = grammar.rules[1]
    code = saved.translated_code(grammar).to_s
    code.scan("\n#line 3\n").size.should eq(2)
    saved.token_code.try(&.location.try(&.first_line)).should eq(5)
  end
end
