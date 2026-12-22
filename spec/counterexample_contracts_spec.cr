require "./spec_helper"

private def counterexample_contract_states(text = "%%\nstart: start start | 'a';\n")
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("counterexample.y", text))).parse
  grammar.prepare
  states = Lrama::States.new(grammar)
  states.compute
  state = states.states.find(&.has_conflicts?) || raise "Missing conflict"
  {states, state}
end

private def counterexample_contract_context
  states, state = counterexample_contract_states
  engine = Lrama::Counterexamples.new(states)
  {engine, engine.compute(state).first}
end

private class MissingCounterexamplePath < Lrama::Counterexamples
  private def shortest_path(conflict_state : Lrama::State, conflict_reduce_item : Lrama::State::Item, conflict_term : Lrama::Grammar::Symbol) : Array(Lrama::Counterexamples::StateItem)?
    nil
  end
end

private class ProjectedCounterexample < Lrama::Counterexamples::Example
  def initialize(@projection : Array(Lrama::Counterexamples::StateItem), conflict : Lrama::State::ShiftReduceConflict | Lrama::State::ReduceReduceConflict, symbol : Lrama::Grammar::Symbol, engine : Lrama::Counterexamples)
    super(nil, nil, conflict, symbol, engine)
  end

  def path1 : Array(Lrama::Counterexamples::StateItem)
    @projection
  end

  def path2 : Array(Lrama::Counterexamples::StateItem)
    @projection
  end
end

{
  "shift_reduce"  => "%%\nstart: start start | 'a';\n",
  "reduce_reduce" => "%%\nstart: first | second;\nfirst: 'a';\nsecond: 'a';\n",
}.each do |type, text|
  it "retains computed #{type} examples when a search returns no path" do
    states, state = counterexample_contract_states(text)
    examples = MissingCounterexamplePath.new(states).compute(state)
    examples.size.should eq(1)
    examples.first.type.to_s.should eq(type)
    examples.first.path2.should be_nil
    examples.first.path1.should be_nil if type == "reduce_reduce"
  end
end

it "retains nil counterexample paths independently of conflict metadata" do
  engine, original = counterexample_contract_context
  example = Lrama::Counterexamples::Example.new(nil, nil, original.conflict, original.conflict_symbol, engine)
  example.path1.should be_nil
  example.path2.should be_nil
  example.conflict.same?(original.conflict).should be_true
  example.conflict_symbol.same?(original.conflict_symbol).should be_true
  example.type.should eq(:shift_reduce)
end

it "guards missing path queries without replacing stored nil values" do
  engine, original = counterexample_contract_context
  example = Lrama::Counterexamples::Example.new(nil, nil, original.conflict, original.conflict_symbol, engine)
  expect_raises(Exception, "Counterexample path1 is missing") { example.path1_item }
  expect_raises(Exception, "Counterexample path2 is missing") { example.path2_item }
  expect_raises(Exception, "Counterexample path1 is missing") { example.derivations1 }
  expect_raises(Exception, "Counterexample path2 is missing") { example.derivations2 }
  example.path1.should be_nil
  example.path2.should be_nil
end

it "distinguishes supplied empty paths from missing paths" do
  engine, original = counterexample_contract_context
  left = [] of Lrama::Counterexamples::StateItem
  right = [] of Lrama::Counterexamples::StateItem
  example = Lrama::Counterexamples::Example.new(left, right, original.conflict, original.conflict_symbol, engine)
  example.path1.same?(left).should be_true
  example.path2.same?(right).should be_true
  expect_raises(IndexError) { example.path1_item }
  expect_raises(IndexError) { example.derivations2 }
  example.path1.same?(left).should be_true
  example.path2.same?(right).should be_true
end

it "preserves shared path mutation and caches derivations independently" do
  engine, original = counterexample_contract_context
  left = (original.path1 || raise "Missing original path").dup
  right = (original.path2 || raise "Missing original path").dup
  example = Lrama::Counterexamples::Example.new(left, right, original.conflict, original.conflict_symbol, engine)
  example.path1.same?(left).should be_true
  example.path2.same?(right).should be_true
  example.path1_item.should eq(left.last.item)
  first = example.derivations1
  second = example.derivations2
  first.same?(second).should be_false
  before = {first.render_for_report, second.render_for_report}
  left.clear
  right.clear
  example.derivations1.same?(first).should be_true
  example.derivations2.same?(second).should be_true
  {first.render_for_report, second.render_for_report}.should eq(before)
  expect_raises(IndexError) { example.path1_item }
end

it "keeps stored item paths distinct from projected derivation paths" do
  engine, original = counterexample_contract_context
  projection = original.path1 || raise "Missing original path"
  example = ProjectedCounterexample.new(projection, original.conflict, original.conflict_symbol, engine)
  expect_raises(Exception, "Counterexample path1 is missing") { example.path1_item }
  expect_raises(Exception, "Counterexample path2 is missing") { example.path2_item }
  example.derivations1.render_for_report.should eq(example.derivations2.render_for_report)
  example.derivations1.same?(example.derivations1).should be_true
end
