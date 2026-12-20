require "./spec_helper"

private def auxiliary_parse
  text = "%{OLD_PROLOGUE%}\n%%\nstart: %empty;\n%%\nOLD_EPILOGUE"
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("aux.y", text))).parse
end

private def auxiliary_generator(grammar : Lrama::Grammar)
  grammar.prepare
  states = Lrama::States.new(grammar)
  states.compute
  Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables)
end

private def auxiliary_render(generator : Lrama::Generator::Crystal)
  String.build { |io| generator.render(io) }
end

describe "Auxiliary code projections" do
  it "renders post-parse aux edits through an already constructed generator" do
    grammar = auxiliary_parse
    generator = auxiliary_generator(grammar)
    grammar.aux.prologue = "NEW_PROLOGUE"
    grammar.aux.epilogue = "NEW_EPILOGUE"
    rendered = auxiliary_render(generator)
    rendered.should contain("NEW_PROLOGUE")
    rendered.should contain("NEW_EPILOGUE")
    rendered.should_not contain("OLD_PROLOGUE")
    rendered.should_not contain("OLD_EPILOGUE")
  end

  it "clears rendered code without stale copies" do
    grammar = auxiliary_parse
    generator = auxiliary_generator(grammar)
    grammar.aux.prologue = nil
    grammar.aux.epilogue = nil
    rendered = auxiliary_render(generator)
    rendered.should_not contain("OLD_PROLOGUE")
    rendered.should_not contain("OLD_EPILOGUE")
  end

  it "shares root compatibility readers and setters with the same aux object" do
    grammar = auxiliary_parse
    aux = grammar.aux
    grammar.prologue = "root prologue"
    grammar.epilogue = "root epilogue"
    grammar.prologue_first_lineno = 12
    grammar.epilogue_first_lineno = 34
    {aux.prologue, aux.epilogue, aux.prologue_first_lineno, aux.epilogue_first_lineno}.should eq({"root prologue", "root epilogue", 12, 34})
    aux.prologue = "aux prologue"
    aux.epilogue = "aux epilogue"
    aux.prologue_first_lineno = -1
    aux.epilogue_first_lineno = nil
    {grammar.prologue, grammar.epilogue, grammar.prologue_first_lineno, grammar.epilogue_first_lineno}.should eq({"aux prologue", "aux epilogue", -1, nil})
    grammar.aux.same?(aux).should be_true
    grammar.prologue = nil
    grammar.epilogue = nil
    grammar.prologue_first_lineno = nil
    {aux.prologue, aux.epilogue, aux.prologue_first_lineno}.should eq({nil, nil, nil})
  end

  it "keeps empty text distinct from nil and line metadata independent" do
    grammar = auxiliary_parse
    grammar.aux.prologue = ""
    grammar.aux.epilogue = ""
    grammar.aux.prologue_first_lineno = 7
    grammar.aux.epilogue_first_lineno = 9
    {grammar.prologue, grammar.epilogue}.should eq({"", ""})
    grammar.prologue = nil
    grammar.epilogue = nil
    {grammar.prologue_first_lineno, grammar.epilogue_first_lineno}.should eq({7, 9})
  end
end

private class AuxiliaryReaderOverrideGrammar < Lrama::Grammar
  @public_view = Lrama::Grammar::Auxiliary.new

  def aux : Lrama::Grammar::Auxiliary
    @public_view
  end

  def stored_aux : Lrama::Grammar::Auxiliary
    @aux
  end
end

describe "Source root-writer storage" do
  it "writes stored aux even when a subclass overrides its public reader" do
    grammar = AuxiliaryReaderOverrideGrammar.new
    grammar.prologue = "stored prologue"
    grammar.epilogue = "stored epilogue"
    grammar.prologue_first_lineno = 2
    grammar.epilogue_first_lineno = 3
    grammar.stored_aux.prologue.should eq("stored prologue")
    grammar.stored_aux.epilogue.should eq("stored epilogue")
    grammar.stored_aux.prologue_first_lineno.should eq(2)
    grammar.stored_aux.epilogue_first_lineno.should eq(3)
    grammar.aux.prologue.should be_nil
    grammar.aux.epilogue.should be_nil
  end
end
