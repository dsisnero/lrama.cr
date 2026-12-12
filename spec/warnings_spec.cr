require "./spec_helper"

private def parse_grammar(text : String)
  grammar_file = Lrama::Lexer::GrammarFile.new("warnings.y", text)
  parser = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file))
  parser.parse
end

describe Lrama::Warnings do
  it "emits implicit empty warnings" do
    grammar = parse_grammar([
      "%%",
      "expr: ;",
      "%%",
      "",
    ].join("\n"))

    output = IO::Memory.new
    logger = Lrama::Logger.new(output)
    warnings = Lrama::Warnings.new(logger, true)

    warnings.warn(grammar, Lrama::States.new(grammar))

    output.to_s.should eq("warning: warnings.y:2:0: empty rule for expr without %empty\n   2 | expr: ;\n     | ^~~~\n")
  end

  it "emits name conflicts for parameterized rules" do
    grammar = parse_grammar([
      "%token list",
      "%token term",
      "%rule list(X): X",
      "%%",
      "expr: list(term);",
      "%%",
      "",
    ].join("\n"))
    grammar.prepare

    output = IO::Memory.new
    logger = Lrama::Logger.new(output)
    warnings = Lrama::Warnings.new(logger, true)

    warnings.warn(grammar, Lrama::States.new(grammar))

    output.to_s.includes?("warning: warning: parameterized rule name \"list\" conflicts with symbol name").should be_true
  end

  it "emits useless precedence warnings" do
    grammar = parse_grammar([
      "%left PLUS",
      "%token PLUS",
      "%%",
      "expr: PLUS ;",
      "%%",
      "",
    ].join("\n"))
    grammar.prepare

    output = IO::Memory.new
    logger = Lrama::Logger.new(output)
    warnings = Lrama::Warnings.new(logger, true)

    warnings.warn(grammar, Lrama::States.new(grammar))

    output.to_s.includes?("Precedence PLUS").should be_true
  end
  it "uses the current symbol name in unused precedence warnings" do
    grammar = parse_grammar("%left PLUS\n%%\nexpr: PLUS ;\n%%\n")
    grammar.prepare
    symbol = grammar.precedences.first.symbol || raise "Expected precedence symbol"
    symbol.id = Lrama::Grammar::Symbol::Id.new(name: "RENAMED", kind: :ident)
    output = IO::Memory.new
    warning = Lrama::Warnings::UselessPrecedence.new(Lrama::Logger.new(output), true)
    warning.warn(grammar, Lrama::States.new(grammar))
    output.to_s.should contain("Precedence RENAMED (line: 1) is defined but not used in any rule.")
  end
end
