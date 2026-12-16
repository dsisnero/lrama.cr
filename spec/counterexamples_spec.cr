require "./spec_helper"

private def build_states(text : String)
  grammar_file = Lrama::Lexer::GrammarFile.new("counterexamples.y", text)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new)
  states.compute
  states
end

describe Lrama::Counterexamples do
  it "computes counterexamples for conflicted states" do
    grammar_text = <<-Y
      %token ID
      %%
      start: start start
           | ID
           ;
      %%
      Y

    states = build_states(grammar_text)
    conflict_state = states.states.find(&.has_conflicts?)
    conflict_state.should_not be_nil

    counterexamples = Lrama::Counterexamples.new(states)
    examples = counterexamples.compute(conflict_state || raise "Conflict state missing")
    examples.size.should eq(1)
    examples.first.derivations1.render_strings_for_report.join("\n").should contain("• ID")
    examples.first.derivations2.render_strings_for_report.join("\n").should contain("start")
  end
end

private class CounterexampleResultProbe < Lrama::Counterexamples
  def result
    with_timeout("result") { [1, 2, 3] }
  end

  def failure(raise_error : Bool = true)
    with_timeout("failure") do
      raise ArgumentError.new("counterexample failure") if raise_error
      [1, 2, 3]
    end
  end
end

it "preserves typed path results and exceptions across the timeout fiber" do
  states = build_states("%%\nstart: 'a';\n")
  probe = CounterexampleResultProbe.new(states)
  probe.result.should eq([1, 2, 3])
  expect_raises(ArgumentError, "counterexample failure") { probe.failure }
end
