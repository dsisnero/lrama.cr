require "./spec_helper"

it "accepts a tag on a zero-arity inline definition" do
  source = "%token A\n%rule %inline none <Int32>: %empty { $$ = 9; };\n%%\nstart: none A;\n"
  file = Lrama::Lexer::GrammarFile.new("none.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  definition = grammar.parameterized_rules.first
  definition.required_parameters_count.should eq(0)
  definition.tag.try(&.member).should eq("Int32")
  grammar.prepare
  grammar.validate!
  grammar.rules.last.rhs!.map(&.name).should eq(["A"])
end
