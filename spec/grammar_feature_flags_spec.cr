require "./spec_helper"

private def flag_parse(text : String, locations = false)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("flags.y", text)), locations).parse
end

describe "Source bare feature flags" do
  it "reads the source defaults" do
    grammar = Lrama::Grammar.new
    {grammar.locations, grammar.required, grammar.no_stdlib}.should eq({false, false, false})
  end

  it "shares supported Boolean setters with native predicate readers" do
    grammar = Lrama::Grammar.new
    [true, false].each do |value|
      (grammar.locations = value).should eq(value)
      (grammar.required = value).should eq(value)
      (grammar.no_stdlib = value).should eq(value)
      {grammar.locations, grammar.required, grammar.no_stdlib}.should eq({value, value, value})
      {grammar.locations?, grammar.required?, grammar.no_stdlib?}.should eq({value, value, value})
    end
  end

  it "keeps directive state writable before inference" do
    grammar = flag_parse("%locations\n%require \"3.8\"\n%no-stdlib\n%%\nstart: %empty;\n")
    {grammar.locations, grammar.required, grammar.no_stdlib}.should eq({true, true, true})
    grammar.locations = false
    grammar.required = false
    grammar.no_stdlib = false
    grammar.prepare
    {grammar.locations, grammar.required, grammar.no_stdlib}.should eq({false, false, false})
  end

  it "infers real location references while preserving the other flags" do
    grammar = flag_parse("%token A\n%%\nstart: A { @$ = @1; };\n")
    grammar.locations.should be_false
    grammar.prepare
    grammar.locations.should be_true
    grammar.locations = false
    grammar.set_locations
    {grammar.locations, grammar.required, grammar.no_stdlib}.should eq({true, false, false})
    explicit = flag_parse("%%\nstart: %empty;\n", true)
    explicit.prepare
    explicit.locations.should be_true
  end
end

private class PredicateOverrideGrammar < Lrama::Grammar
  def locations? : Bool
    true
  end

  def required? : Bool
    true
  end

  def no_stdlib? : Bool
    true
  end
end

describe "Bare flag storage" do
  it "reads source fields without dispatching through native predicate overrides" do
    grammar = PredicateOverrideGrammar.new
    {grammar.locations, grammar.required, grammar.no_stdlib}.should eq({false, false, false})
    {grammar.locations?, grammar.required?, grammar.no_stdlib?}.should eq({true, true, true})
  end
end

describe "Source flag consumers" do
  it "uses bare no_stdlib for library loading" do
    grammar = PredicateOverrideGrammar.new
    Lrama::Stdlib.merge_into(grammar)
    grammar.parameterized_rules.should_not be_empty
  end

  it "uses bare required for warning dispatch" do
    grammar = PredicateOverrideGrammar.new
    output = IO::Memory.new
    Lrama::Warnings::Required.new(Lrama::Logger.new(output), true).warn(grammar)
    output.to_s.should eq("")
  end

  it "uses bare locations in generated output" do
    grammar = PredicateOverrideGrammar.new
    grammar.nodes = flag_parse("%%\nstart: %empty;\n").nodes
    grammar.evaluate_nodes
    grammar.prepare
    states = Lrama::States.new(grammar)
    states.compute
    rendered = String.build do |io|
      Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables).render(io)
    end
    rendered.should contain("HAS_LOCATIONS = false")
  end
end
