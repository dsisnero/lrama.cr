require "./spec_helper"

private def declarations_parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("declarations.y", text))).parse
end

describe "Ordered declaration nodes" do
  it "retains one ordered stream and evaluates it once after parsing" do
    grammar = declarations_parse("%token NUM\n%type <i> expr\n%start expr\n%%\nexpr: NUM;\n%%\n")
    grammar.nodes.map(&.class.name.split("::").last).should eq(["TokenDecl", "TypeDecl", "StartDecl", "Rule", "EpilogueDecl"])
    grammar.terms.count { |symbol| symbol.name == "NUM" }.should eq(1)
    grammar.types.size.should eq(1)
    grammar.rule_builders.size.should eq(1)
    grammar.prepare
    grammar.types.size.should eq(1)
    grammar.rule_builders.size.should eq(1)
  end

  it "supports manual nodes with mutable declaration tags and ordered effects" do
    file = Lrama::Lexer::GrammarFile.new("manual.y", "NUM")
    location = Lrama::Lexer::Location.new(file, 1, 0, 1, 3)
    token = Lrama::Grammar::Node::Token.new(id: Lrama::Lexer::Token::Ident.new("NUM", location), location: location)
    tag = Lrama::Lexer::Token::Tag.new("<i>", location)
    token.tag = tag
    grammar = Lrama::Grammar.new
    grammar.nodes << Lrama::Grammar::Node::DefineDecl.new(variable: "value", value: "first", location: location)
    grammar.nodes << Lrama::Grammar::Node::TokenDecl.new(tokens: [token], location: location)
    grammar.nodes << Lrama::Grammar::Node::DefineDecl.new(variable: "value", value: "last", location: location)
    grammar.evaluate_nodes
    grammar.define["value"].should eq("last")
    grammar.find_symbol_by_s_value!("NUM").tag.same?(tag).should be_true
  end

  it "collects every param block and applies common params to both lists" do
    grammar = declarations_parse("%lex-param {int a} {int b}\n%param {int both}\n%parse-param {int c}\n%%\nexpr: ;\n")
    grammar.lex_params.map(&.strip).should eq(["int a", "int b", "int both"])
    grammar.parse_params.map(&.strip).should eq(["int both", "int c"])
  end

  it "rejects a terminal redeclared as a nonterminal during evaluation" do
    expect_raises(ParseError, "symbol NUM redeclared as a nonterminal") do
      declarations_parse("%token NUM\n%nterm NUM\n%%\nexpr: NUM;\n")
    end
  end

  it "validates literal tokens before losing their source locations" do
    expect_raises(ParseError, "Only ASCII characters are allowed") do
      declarations_parse("%%\nexpr: 'é';\n")
    end
  end

  it "rejects empty rule sections at parse time and permits an implicit empty RHS" do
    ["", "%%\n", "%%\n%%\n", "%token NUM\n"].each do |text|
      expect_raises(ParseError, "parse error on value") { declarations_parse(text) }
    end
    declarations_parse("%%\nexpr:\n").rule_builders.size.should eq(1)
  end
end
