require "./spec_helper"

private def lowering_grammar(text : String)
  file = Lrama::Lexer::GrammarFile.new("lowering.y", text)
  Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
end

describe "Rule identity and source locations" do
  it "keeps the LHS identity, alias and source site separate" do
    grammar = lowering_grammar("%token NUM\n%%\nexpr[result]: NUM[item] { $result = $item; };\n%%\n")
    builder = grammar.rule_builders.first
    builder.lhs.try(&.name).should eq("expr")
    builder.lhs_alias_name.should eq("result")
    builder.lhs_location.try(&.first_line).should eq(3)
    grammar.prepare
    rule = grammar.rules.find { |entry| entry.lhs.try(&.name) == "expr" } || raise "Expected rule"
    rule._lhs.same?(builder.lhs).should be_true
    rule._lhs_location.same?(builder.lhs_location).should be_true
    rule._rhs!.map(&.name).should eq(["NUM"])
    rule._rhs!.first.should eq(Lrama::Grammar::Symbol::Id.new(name: "NUM", kind: :ident))
    rule._rhs_locations.try(&.first.try(&.first_line)).should eq(3)
    rule.lhs.try(&.alias_name).should be_nil
    references = rule.token_code.try(&.references) || raise "Expected action"
    references.first.name.should eq("$")
    references.last.number.should eq(1)
  end

  it "reuses generated identities while retaining each call site" do
    grammar = lowering_grammar("%token NUM\n%rule pair(X): X;\n%%\nexpr: pair(NUM) pair(NUM);\n%%\n")
    grammar.prepare
    rule = grammar.rules.find { |entry| entry.lhs.try(&.name) == "expr" } || raise "Expected rule"
    rule._rhs!.map(&.name).should eq(["pair_NUM", "pair_NUM"])
    rule._rhs!.first.same?(rule._rhs!.last).should be_true
    locations = rule._rhs_locations || raise "Expected locations"
    locations.first.try(&.first_column).should_not eq(locations.last.try(&.first_column))
    cached = grammar.parameterized_resolver.created_lhs_list.first
    cached.same?(rule._rhs!.first).should be_true
    cached.responds_to?(:location).should be_false
  end

  it "uses nil synthetic midrule sites and retains surrounding symbol sites" do
    grammar = lowering_grammar("%token NUM\n%%\nexpr: NUM { $1 }[mid] NUM { $mid };\n%%\n")
    grammar.prepare
    parent = grammar.rules.find { |entry| entry.lhs.try(&.name) == "expr" } || raise "Expected parent"
    locations = parent._rhs_locations || raise "Expected locations"
    locations.size.should eq(3)
    locations.first.should_not be_nil
    locations[1].should be_nil
    locations.last.should_not be_nil
    derived = grammar.rules.find { |entry| !entry.position_in_original_rule_rhs.nil? } || raise "Expected midrule"
    derived._lhs_location.should be_nil
    derived._rhs_locations.should eq([] of Lrama::Lexer::Location?)
    derived._lhs.try(&.name).should eq("@1")
  end

  it "uses the explicit start directive site and nil accept/EOF sites" do
    grammar = lowering_grammar("%start expr\n%token NUM\n%%\nother: NUM;\nexpr: NUM;\n%%\n")
    grammar.prepare
    accept = grammar.rules.first
    accept._lhs.try(&.name).should eq("$accept")
    accept._lhs_location.should be_nil
    accept._rhs!.map(&.name).should eq(["expr", "YYEOF"])
    accept._rhs_locations.try(&.first.try(&.first_line)).should eq(1)
    accept._rhs_locations.try(&.last).should be_nil
    accept.lineno.should eq(1)
  end

  it "distinguishes an implicit start LHS site from its production line" do
    grammar = lowering_grammar("%token NUM\n%%\nexpr:\n NUM;\n%%\n")
    grammar.prepare
    accept = grammar.rules.first
    accept._rhs_locations.try(&.first.try(&.first_line)).should eq(3)
    accept.lineno.should eq(4)
  end

  it "preserves equal literal identities with independent source sites" do
    grammar = lowering_grammar("%%\nexpr: '+' '+';\n%%\n")
    grammar.prepare
    rule = grammar.rules.find { |entry| entry.lhs.try(&.name) == "expr" } || raise "Expected rule"
    rule._rhs!.map(&.kind).should eq([:char, :char])
    rule._rhs!.first.should eq(rule._rhs!.last)
    rule._rhs!.first.same?(rule._rhs!.last).should be_false
    sites = rule._rhs_locations || raise "Expected sites"
    sites.first.should_not eq(sites.last)
  end

  it "retains LHS aliases and sites through inline expansion" do
    grammar = lowering_grammar("%rule %inline one: 'a' | 'b';\n%%\nexpr[result]: one { $result = 1; };\n%%\n")
    grammar.prepare
    rules = grammar.rules.select { |entry| entry.lhs.try(&.name) == "expr" }
    rules.size.should eq(2)
    rules.each do |rule|
      rule._lhs_location.try(&.first_line).should eq(3)
      rule.token_code.try(&.references.first.name).should eq("$")
      rule.lhs.try(&.alias_name).should be_nil
    end
  end

  it "reports undefined RHS symbols using their occurrence location" do
    grammar = lowering_grammar("%%\nexpr: MISSING;\n%%\n")
    error = expect_raises(Exception, "symbol MISSING is used, but is not defined as a token and has no rules") { grammar.prepare }
    message = error.message || raise "Expected diagnostic"
    message.should contain("lowering.y:2:")
  end

  it "rejects accept-rule construction without productions and duplicate start directives" do
    expect_raises(Exception, "no rules in the input grammar") { Lrama::Grammar.new.add_accept_rule }
    expect_raises(Exception, "Start non-terminal is already set to expr (line: 1). Cannot set to other (line: 2).") do
      lowering_grammar("%start expr\n%start other\n%%\nexpr: ;\nother: ;\n%%\n")
    end
  end
end
