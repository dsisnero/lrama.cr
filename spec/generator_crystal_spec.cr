require "./spec_helper"

describe Lrama::Generator::Crystal do
  it "renders a Crystal parser class with tables" do
    text = [
      "%token NUM",
      "%%",
      "start: NUM ;",
      "%%",
      "",
    ].join("\n")
    grammar_file = Lrama::Lexer::GrammarFile.new("gen_parser.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
    grammar.prepare

    tables = Lrama::Generator::Crystal::Tables.new(
      yypact: [0, -1],
      yypgoto: [0],
      yydefact: [0, 0],
      yydefgoto: [0],
      yytable: [0],
      yycheck: [0],
      yyr1: [0, 1],
      yyr2: [0, 1],
      yylast: 0,
      yypact_ninf: -1,
      yytable_ninf: -1,
      yyfinal: 0,
      error_symbol: 1,
      eof_symbol: 0,
      yyntokens: grammar.terms.size
    )

    generator = Lrama::Generator::Crystal.new(grammar, tables, "MyParser")
    output = IO::Memory.new
    generator.render(output)

    rendered = output.to_s
    rendered.includes?("class MyParser < Lrama::Runtime::Parser").should be_true
    rendered.includes?("YYPACT = [0, -1]").should be_true
    rendered.includes?("YYFINAL = 0").should be_true
  end

  it "renders readable token names in generated diagnostics" do
    text = [
      "%token NUM \"number\"",
      "%%",
      "start: NUM ;",
      "%%",
      "",
    ].join("\n")
    grammar_file = Lrama::Lexer::GrammarFile.new("gen_parser.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
    grammar.prepare

    tables = Lrama::Generator::Crystal::Tables.new(
      yypact: [0, -1],
      yypgoto: [0],
      yydefact: [0, 0],
      yydefgoto: [0],
      yytable: [0],
      yycheck: [0],
      yyr1: [0, 1],
      yyr2: [0, 1],
      yylast: 0,
      yypact_ninf: -1,
      yytable_ninf: -1,
      yyfinal: 0,
      error_symbol: 1,
      eof_symbol: 0,
      yyntokens: grammar.terms.size
    )

    generator = Lrama::Generator::Crystal.new(grammar, tables, "MyParser")
    output = IO::Memory.new
    generator.render(output)

    rendered = output.to_s
    rendered.should match(/when 3\s*\n\s*"number"/)
    rendered.includes?("\"258\"").should be_false
  end

  it "infers Crystal casts for declared symbol tags" do
    text = [
      "%token <String> NAME",
      "%token <val> LEGACY",
      "%type <String> start optional",
      "%lexer {",
      "  token NAME /[a-z]+/ string",
      "}",
      "%%",
      "start: NAME LEGACY optional { $$ = $1; puts $2; puts $3; } ;",
      "optional: %empty { $$ = nil; } ;",
      "%%",
      "",
    ].join("\n")
    grammar_file = Lrama::Lexer::GrammarFile.new("gen_parser.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
    grammar.prepare

    tables = Lrama::Generator::Crystal::Tables.new(
      yypact: [0, -1],
      yypgoto: [0],
      yydefact: [0, 0, 0, 0],
      yydefgoto: [0],
      yytable: [0],
      yycheck: [0],
      yyr1: [0, 1, 1, 1],
      yyr2: [0, 1, 2, 2],
      yylast: 0,
      yypact_ninf: -1,
      yytable_ninf: -1,
      yyfinal: 0,
      error_symbol: 1,
      eof_symbol: 0,
      yyntokens: grammar.terms.size
    )

    generator = Lrama::Generator::Crystal.new(grammar, tables, "MyParser")
    output = IO::Memory.new
    generator.render(output)

    rendered = output.to_s
    rendered.should contain("value_stack[stack_base + 0].as(String)")
    rendered.should contain("value_stack[stack_base + 2].as?(String)")
    rendered.includes?(".as(val)").should be_false
    rendered.includes?("String.new(@bytes[start, length]).to_f64").should be_true
  end

  it "supports native Crystal type declarations, typed results and runtime requires" do
    text = [
      "%define native.require \"lrama/runtime\"",
      "%token NAME : String",
      "%type start : AstNode",
      "%type items : Array(AstNode)",
      "%lexer { token NAME /[a-z]+/ string }",
      "%%",
      "start: items { $$ = AstNode.new($1); } ;",
      "items: NAME { $$ = [$1]; } ;",
      "%%",
      "",
    ].join("\n")
    grammar_file = Lrama::Lexer::GrammarFile.new("gen_parser.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
    grammar.prepare

    tables = Lrama::Generator::Crystal::Tables.new(
      yypact: [0, -1],
      yypgoto: [0],
      yydefact: [0, 0, 0],
      yydefgoto: [0],
      yytable: [0],
      yycheck: [0],
      yyr1: [0, 1, 1],
      yyr2: [0, 1, 1],
      yylast: 0,
      yypact_ninf: -1,
      yytable_ninf: -1,
      yyfinal: 0,
      error_symbol: 1,
      eof_symbol: 0,
      yyntokens: grammar.terms.size
    )

    generator = Lrama::Generator::Crystal.new(grammar, tables, "MyParser")
    output = IO::Memory.new
    generator.render(output)

    rendered = output.to_s
    rendered.lstrip.starts_with?("require \"lrama/runtime\"").should be_true
    rendered.should contain("alias Value = Lrama::Runtime::Value | Array(AstNode) | AstNode")
    rendered.should contain("def result : AstNode?")
    rendered.should contain("value_stack[stack_base + 0].as(Array(AstNode))")
    rendered.should contain("value_stack[stack_base + 0].as(String)")
  end

  it "can return lexer error tokens instead of raising on unmatched bytes" do
    text = [
      "%define lexer.error_token true",
      "%token NUM",
      "%lexer { token NUM /[0-9]+/ int }",
      "%%",
      "start: NUM ;",
      "%%",
      "",
    ].join("\n")
    grammar_file = Lrama::Lexer::GrammarFile.new("gen_parser.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
    grammar.prepare

    tables = Lrama::Generator::Crystal::Tables.new(
      yypact: [0, -1],
      yypgoto: [0],
      yydefact: [0, 0],
      yydefgoto: [0],
      yytable: [0],
      yycheck: [0],
      yyr1: [0, 1],
      yyr2: [0, 1],
      yylast: 0,
      yypact_ninf: -1,
      yytable_ninf: -1,
      yyfinal: 0,
      error_symbol: 1,
      eof_symbol: 0,
      yyntokens: grammar.terms.size
    )

    generator = Lrama::Generator::Crystal.new(grammar, tables, "MyParser")
    output = IO::Memory.new
    generator.render(output)

    rendered = output.to_s
    rendered.includes?("return Lrama::Runtime::Token.new(MyParser::YYERROR, location: location, byte_start: start, byte_end: start + 1)").should be_true
    rendered.includes?("Unexpected character").should be_false
  end

  it "translates rule actions into Crystal expressions" do
    text = [
      "%token NUM",
      "%%",
      "start: NUM { $$ = $1 } ;",
      "%%",
      "",
    ].join("\n")
    grammar_file = Lrama::Lexer::GrammarFile.new("gen_parser.y", text)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
    grammar.prepare

    tables = Lrama::Generator::Crystal::Tables.new(
      yypact: [0, -1],
      yypgoto: [0],
      yydefact: [0, 0],
      yydefgoto: [0],
      yytable: [0],
      yycheck: [0],
      yyr1: [0, 1],
      yyr2: [0, 1],
      yylast: 0,
      yypact_ninf: -1,
      yytable_ninf: -1,
      yyfinal: 0,
      error_symbol: 1,
      eof_symbol: 0,
      yyntokens: grammar.terms.size
    )

    generator = Lrama::Generator::Crystal.new(grammar, tables, "MyParser")
    output = IO::Memory.new
    generator.render(output)

    rendered = output.to_s
    rendered.includes?("value_stack[stack_base + 0]").should be_true
  end
end
