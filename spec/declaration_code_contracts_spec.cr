require "./spec_helper"

private def declaration_contract_location
  Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("declaration.y", "handler"), 1, 0, 1, 7)
end

private def declaration_contract_token(text : String)
  Lrama::Lexer::Token::UserCode.new(text, declaration_contract_location)
end

private def declaration_contract_selectors(name : String)
  [Lrama::Lexer::Token::Ident.new(name, declaration_contract_location)] of Lrama::Lexer::Token::Base
end

private def declaration_contract_parse
  text = "%token <value> A\n%printer { old(); } A\n%destructor { clean(); } A\n%error-token { $$ = 7; } A\n%%\nstart: A;\n"
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("declaration.y", text))).parse
end

describe Lrama::Grammar::Printer do
  it "sets every typed field without copying selectors or code" do
    printer = Lrama::Grammar::Printer.new(declaration_contract_selectors("old"), declaration_contract_token("old();"), 1)
    selectors = declaration_contract_selectors("new")
    code = declaration_contract_token("$$ = 3;")
    (printer.ident_or_tags = selectors).same?(selectors).should be_true
    (printer.token_code = code).same?(code).should be_true
    (printer.lineno = 42).should eq(42)
    printer.ident_or_tags.same?(selectors).should be_true
    printer.token_code.same?(code).should be_true
    printer.lineno.should eq(42)
    printer.translated_code(Lrama::Lexer::Token::Tag.new("<value>", declaration_contract_location)).should eq("((*yyvaluep).value) = 3;")
  end
end

describe "Declaration code records" do
  it "keeps parsed canonical objects through preparation and symbol binding" do
    grammar = declaration_contract_parse
    printer = grammar.printers.first
    destructor = grammar.destructors.first
    error_token = grammar.error_tokens.first
    printer.should be_a(Lrama::Grammar::Printer)
    destructor.should be_a(Lrama::Grammar::Destructor)
    error_token.should be_a(Lrama::Grammar::ErrorToken)
    node = grammar.nodes.select(Lrama::Grammar::Node::PrinterDecl).first
    printer.token_code.same?(node.code).should be_true
    printer.ident_or_tags.same?(node.ident_or_tags).should be_true
    printer.token_code = declaration_contract_token("updated();")
    grammar.prepare
    symbol = grammar.find_symbol_by_s_value!("A")
    symbol.printer.same?(printer).should be_true
    symbol.destructor.same?(destructor).should be_true
    symbol.error_token.same?(error_token).should be_true
    printer.token_code = declaration_contract_token("after_prepare();")
    symbol.printer.try(&.token_code.s_value).should eq("after_prepare();")
    grammar.printers.first.same?(printer).should be_true
  end

  it "returns canonical arrays from source-compatible append helpers" do
    grammar = declaration_contract_parse
    selectors = declaration_contract_selectors("A")
    code = declaration_contract_token("plain();")
    grammar.add_printer(ident_or_tags: selectors, token_code: code, lineno: -2).same?(grammar.printers).should be_true
    grammar.add_destructor(ident_or_tags: selectors, token_code: code, lineno: 9).same?(grammar.destructors).should be_true
    grammar.add_error_token(ident_or_tags: selectors, token_code: code, lineno: 10).same?(grammar.error_tokens).should be_true
    grammar.printers.last.ident_or_tags.same?(selectors).should be_true
    grammar.printers.last.token_code.same?(code).should be_true
    grammar.printers.last.lineno.should eq(-2)
  end

  it "retains native code/targets readers on canonical records" do
    grammar = declaration_contract_parse
    {grammar.printers.first, grammar.destructors.first, grammar.error_tokens.first}.each do |record|
      record.targets.same?(record.ident_or_tags).should be_true
      record.code.same?(record.token_code).should be_true
    end
  end
end

describe "Public declaration arrays" do
  it "retains replacement printer and error-token arrays before preparation" do
    grammar = declaration_contract_parse
    printers = [Lrama::Grammar::Printer.new(declaration_contract_selectors("A"), declaration_contract_token("new();"), 9)]
    errors = [Lrama::Grammar::ErrorToken.new(declaration_contract_selectors("A"), declaration_contract_token("$$ = 8;"), 10)]
    (grammar.printers = printers).same?(printers).should be_true
    (grammar.error_tokens = errors).same?(errors).should be_true
    grammar.prepare
    symbol = grammar.find_symbol_by_s_value!("A")
    symbol.printer.same?(printers.first).should be_true
    symbol.error_token.same?(errors.first).should be_true
  end
end
