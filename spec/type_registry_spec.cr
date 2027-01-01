require "./spec_helper"

private def type_registry_grammar(text = "%token A\n%type <first> start\n%type <second> spare\n%%\nstart: A;\n")
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("types.y", text))).parse
  grammar.types.map! do |type|
    type.id.name == "spare" ? Lrama::Grammar::Type.new(id: Lrama::Grammar::Symbol::Id.new(name: grammar.types.first.id.name, kind: type.id.kind), tag: type.tag, location: type.location) : type
  end
  grammar
end

describe "Type declaration registry contracts" do
  it "retains a replacement array and shared type records before preparation" do
    grammar = type_registry_grammar
    previous = grammar.types
    replacement = previous.reverse
    (grammar.types = replacement).same?(replacement).should be_true
    grammar.types.same?(replacement).should be_true
    grammar.types.first.same?(previous.last).should be_true
    grammar.types.same?(previous).should be_false
    grammar.prepare
    grammar.find_symbol_by_s_value!("start").tag.try(&.s_value).should eq("<first>")
    grammar.types.same?(replacement).should be_true
  end

  it "clears and reappends records into the assigned array" do
    grammar = type_registry_grammar
    previous = grammar.types
    replacement = previous.dup
    grammar.types = replacement
    replacement.clear
    grammar.types.should be_empty
    previous.size.should eq(2)
    id = grammar.rule_builders.first.lhs || raise "Missing LHS"
    (grammar.types << Lrama::Grammar::Type.new(id: id, tag: previous.first.tag)).same?(replacement).should be_true
    grammar.types.last.tag.same?(previous.first.tag).should be_true
    grammar.prepare
    grammar.find_symbol_by_s_value!("start").tag.try(&.s_value).should eq("<first>")
  end

  it "replaces a record with a nil tag before preparation" do
    grammar = type_registry_grammar
    original = grammar.types.last
    replacement = Lrama::Grammar::Type.new(id: original.id, tag: nil)
    grammar.types = [replacement]
    replacement.id.same?(original.id).should be_true
    grammar.prepare
    grammar.find_symbol_by_s_value!("start").tag.should be_nil
    original.tag.try(&.s_value).should eq("<second>")
  end

  it "leaves an already-prepared symbol tag intact after registry replacement" do
    grammar = type_registry_grammar
    grammar.prepare
    symbol = grammar.find_symbol_by_s_value!("start")
    tag = symbol.tag
    grammar.types = [] of Lrama::Grammar::Type
    grammar.types.should be_empty
    symbol.tag.same?(tag).should be_true
    grammar.rules.last.lhs.same?(symbol).should be_true
  end

  it "uses types for generated parameterized nonterminals" do
    grammar = type_registry_grammar("%token A\n%type <value> wrap_A\n%rule wrap(X): X;\n%%\nstart: wrap(A);\n")
    replacement = grammar.types.dup
    grammar.types = replacement
    grammar.prepare
    generated = grammar.find_symbol_by_s_value!("wrap_A")
    generated.tag.same?(replacement.first.tag).should be_true
    grammar.types.same?(replacement).should be_true
  end
end

describe "Type registry error boundaries" do
  it "assigns a type declaration to its previously declared terminal" do
    grammar = type_registry_grammar("%token A\n%type <value> A\n%%\nstart: A;\n")
    grammar.types.should be_empty
    grammar.prepare
    grammar.find_symbol_by_s_value!("A").tag.try(&.s_value).should eq("<value>")
  end

  it "keeps explicit reference tags locationless without losing the action site" do
    grammar = type_registry_grammar("%token A\n%%\nstart: A { $<value>$ = $1; };\n")
    grammar.prepare
    rule = grammar.rules.last
    code = rule.token_code || raise "Missing code"
    tag = code.references.first.ex_tag || raise "Missing explicit tag"
    tag.s_value.should eq("<value>")
    tag.location.should be_nil
    code.location.should_not be_nil
  end
end
