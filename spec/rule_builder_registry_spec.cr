require "./spec_helper"

private def builder_registry_grammar(text = "%token A B\n%%\nstart: A | B;\n")
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("builders.y", text))).parse
end

describe "Rule-builder registry contracts" do
  it "retains a replacement array and its builder identities before preparation" do
    grammar = builder_registry_grammar
    previous = grammar.rule_builders
    replacement = previous.reverse
    (grammar.rule_builders = replacement).same?(replacement).should be_true
    grammar.rule_builders.same?(replacement).should be_true
    grammar.rule_builders.first.same?(previous.last).should be_true
    grammar.rule_builders.same?(previous).should be_false
    grammar.rules.should be_empty
  end

  it "appends through the helper into the assigned array after clear" do
    grammar = builder_registry_grammar
    previous = grammar.rule_builders
    replacement = previous.dup
    grammar.rule_builders = replacement
    replacement.clear
    grammar.rule_builders.should be_empty
    previous.size.should eq(2)
    grammar.add_rule_builder(previous.last).same?(replacement).should be_true
    replacement.first.same?(previous.last).should be_true
    grammar.prepare
    grammar.rules.last._rhs!.map(&.name).should eq(["B"])
  end

  it "creates a detached builder with the supplied counters and grammar resolver" do
    grammar = builder_registry_grammar
    seed = grammar.rule_builders.first
    created = grammar.create_rule_builder(seed.rule_counter, seed.midrule_action_counter)
    created.rule_counter.same?(seed.rule_counter).should be_true
    created.midrule_action_counter.same?(seed.midrule_action_counter).should be_true
    created.parameterized_resolver.same?(grammar.parameterized_resolver).should be_true
    created.rhs.should be_empty
    grammar.rule_builders.size.should eq(2)
    created.lhs = seed.lhs
    created.lhs_location = seed.lhs_location
    created.add_rhs(grammar.rule_builders.last.rhs.first)
    created.complete_input
    created.line = 42
    grammar.rule_builders = [created]
    grammar.prepare
    grammar.rule_builders.first.same?(created).should be_true
    grammar.rules.last._rhs!.map(&.name).should eq(["B"])
    grammar.rules.last.lineno.should eq(42)
  end

  it "replaces the registry during inline expansion while retaining supplied builders" do
    grammar = builder_registry_grammar("%token A B\n%rule %inline atom: A | B;\n%%\nstart: atom;\n")
    replacement = grammar.rule_builders.dup
    original = replacement.first
    grammar.rule_builders = replacement
    grammar.prepare
    grammar.rule_builders.same?(replacement).should be_false
    replacement.first.same?(original).should be_true
    replacement.size.should eq(1)
    grammar.rule_builders.size.should eq(2)
    grammar.rules.map(&._rhs!.map(&.name)).should eq([["start", "YYEOF"], ["A"], ["B"]])
  end

  it "uses the explicit start directive after reversing builders" do
    grammar = builder_registry_grammar("%start start\n%token A B\n%%\nother: B;\nstart: A;\n")
    grammar.rule_builders = grammar.rule_builders.reverse
    grammar.prepare
    grammar.rules.first._rhs!.map(&.name).should eq(["start", "YYEOF"])
    grammar.rules.first.lineno.should eq(1)
  end

  it "rejects an empty replacement at preparation without inventing rules" do
    grammar = builder_registry_grammar
    grammar.rule_builders = [] of Lrama::Grammar::RuleBuilder
    expect_raises(Exception, "no rules in the input grammar") { grammar.prepare }
    grammar.rules.should be_empty
  end
end
