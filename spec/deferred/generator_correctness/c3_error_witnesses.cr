# ameba:disable Lint/SpecFilename
# Intentionally opt-in; promote repaired contracts to *_spec.cr before phase closure.
require "./support"

private def witness_fixture(source : String)
  grammar = DeferredGeneratorCorrectness.lower_y(source)
  states = Lrama::States.new(grammar)
  states.compute
  table = Lrama::TableBuilder.new(states, grammar)
  {grammar, states, DeferredGeneratorCorrectness::ReplayParser.new(table)}
end

private def replay_witnesses(source : String)
  grammar, states, parser = witness_fixture(source)
  numbers = DeferredGeneratorCorrectness.symbol_numbers(grammar)
  entries = Lrama::Reporter::Errors.new(errors: true).entries(states)
  entries.should_not be_empty
  entries.each do |entry|
    entry.inputs.should_not be_empty
    entry.inputs.each do |input|
      replay = parser.execute(input.map { |name| numbers[name] })
      replay.status.should eq(1)
      replay.error_state.should eq(entry.state_id)
    end
  end
end

private def longer_witness_source : String
  <<-Y
    %token A B X Y BAD
    %%
    start: a X | b X Y;
    a: A;
    b: A | B B;
    Y
end

describe "C3 deferred: executable error-state witnesses" do
  it "replays ordinary reported witnesses in the real runtime (helper control)" do
    source = "%token A B BAD\n%%\nstart: A B;\n"
    grammar, _, parser = witness_fixture(source)
    numbers = DeferredGeneratorCorrectness.symbol_numbers(grammar)
    accepted = parser.execute([numbers["A"], numbers["B"]])
    accepted.status.should eq(0)
    accepted.error_state.should be_nil
    replay_witnesses(source)
  end

  it "never advertises an accepted input or a different error state" do
    replay_witnesses(longer_witness_source)
  end

  it "retains a longer valid witness when the shortest derivation is shadowed" do
    grammar, states, parser = witness_fixture(longer_witness_source)
    numbers = DeferredGeneratorCorrectness.symbol_numbers(grammar)
    replay = parser.execute(["B", "B", "X", "end of file"].map { |name| numbers[name] })
    replay.status.should eq(1)
    state = replay.error_state || raise "Expected reachable error state"
    entry = Lrama::Reporter::Errors.new(errors: true).entries(states).find { |candidate| candidate.state_id == state }
    entry.should_not be_nil
    if entry
      # Merely deleting all false shortest-path candidates loses this state.
      entry.inputs.any? do |input|
        result = parser.execute(input.map { |name| numbers[name] })
        result.status == 1 && result.error_state == state
      end.should be_true
    end
  end
end
