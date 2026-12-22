require "json"
require "../../src/lrama"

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

private def build(text : String, mode : String)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("counterexample.y", text))).parse
  grammar.define["lr.type"] = mode
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_ielr if mode == "ielr"
  {grammar, states}
end

private def point(value : Lrama::Counterexamples::StateItem)
  {value.id, value.state.id, value.item.rule_id, value.item.position, value.type.to_s}
end

private def path(value : Array(Lrama::Counterexamples::StateItem)?)
  value.try(&.map { |entry| point(entry) })
end

private def tree(value : Lrama::Counterexamples::Derivation?) : JSON::Any
  return JSON::Any.new(nil) unless value
  JSON.parse({value.item.rule_id, value.item.position, tree(value.left), tree(value.right)}.to_json)
end

private def graph(states : Lrama::States)
  states.states.map do |state|
    {state.id, state.kernels.map { |item| {item.rule_id, item.position} }, state.closure.map { |item| {item.rule_id, item.position} },
     state.transitions.map { |step| {step.next_sym.number, step.to_state.id} }, state.reduces.map { |reduce| {reduce.rule.id, reduce.look_ahead.try(&.map(&.number))} }, state.default_reduction_rule.try(&.id),
     state.conflicts.map { |conflict| {conflict.type.to_s, conflict.symbols.map(&.number)} }}
  end
end

private def example(value : Lrama::Counterexamples::Example)
  one, two = value.derivations1, value.derivations2
  {value.type.to_s, value.conflict_symbol.number, path(value.path1), path(value.path2),
   {value.path1_item.rule_id, value.path1_item.position}, {value.path2_item.rule_id, value.path2_item.position}, tree(one), tree(two),
   one.render_strings_for_report, two.render_strings_for_report, one.render_for_report, two.render_for_report,
   one.same?(value.derivations1), two.same?(value.derivations2), one.same?(two)}
end

fixture = JSON.parse(File.read("spec/fixtures/counterexample_contracts/cases.json")).as_a
observations = [] of String
errors = [] of String
first = nil.as(Tuple(Lrama::Counterexamples, Lrama::Counterexamples::Example)?)
fixture.each do |entry|
  ["lalr", "ielr"].each do |mode|
    _, states = build(entry["source"].as_s, mode)
    engine = Lrama::Counterexamples.new(states)
    before = graph(states)
    observations << {"graph", entry["name"].as_s, mode, before}.to_json
    transitions = engine.transitions.map { |(item, sym), target| {point(item), sym.number, point(target)} }
    productions = engine.productions.map { |item, targets| {point(item), targets.map { |target| point(target) }} }
    observations << {"search", entry["name"].as_s, mode, transitions, productions}.to_json
    results = states.states.compact_map do |state|
      next unless state.has_conflicts?
      values = engine.compute(state)
      if model = values.first?
        first ||= {engine, model}
      end
      {state.id, values.map { |value| example(value) }}
    end
    observations << {"examples", entry["name"].as_s, mode, results}.to_json
    reporter = Lrama::Reporter.new({:counterexamples => true, :grammar => true, :itemsets => true, :lookaheads => true, :solved => true})
    output = IO::Memory.new
    reporter.report(output, states)
    repeated = IO::Memory.new
    reporter.report(repeated, states)
    observations << {"report", entry["name"].as_s, mode, output.to_s, output.to_s == repeated.to_s, before == graph(states)}.to_json
  end
end
engine, original = first || raise "Missing first example"
[nil, [] of Lrama::Counterexamples::StateItem, original.path1].each_with_index do |left, left_index|
  [nil, [] of Lrama::Counterexamples::StateItem, original.path2].each_with_index do |right, right_index|
    value = Lrama::Counterexamples::Example.new(left, right, original.conflict, original.conflict_symbol, engine)
    observations << {"constructor", left_index, right_index, path(value.path1), path(value.path2), value.type.to_s, value.conflict.same?(original.conflict), value.conflict_symbol.same?(original.conflict_symbol), value.path1.same?(left), value.path2.same?(right)}.to_json
  end
end
[nil, [] of Lrama::Counterexamples::StateItem].each_with_index do |items, index|
  value = Lrama::Counterexamples::Example.new(items, items, original.conflict, original.conflict_symbol, engine)
  ["path1_item", "path2_item", "derivations1", "derivations2"].each do |method|
    begin
      case method
      when "path1_item"   then value.path1_item
      when "path2_item"   then value.path2_item
      when "derivations1" then value.derivations1
      when "derivations2" then value.derivations2
      end
    rescue error
      errors << {"invalid", index, method, error.class.name, error.message, path(value.path1), path(value.path2)}.to_json
      next
    end
    raise "Expected invalid path query to fail"
  end
end
left = (original.path1 || raise "Missing original path").dup
right = (original.path2 || raise "Missing original path").dup
value = Lrama::Counterexamples::Example.new(left, right, original.conflict, original.conflict_symbol, engine)
one, two = value.derivations1, value.derivations2
before = {tree(one), tree(two), one.render_for_report, two.render_for_report}
left.clear
right.clear
observations << {"cached", path(value.path1), path(value.path2), one.same?(value.derivations1), two.same?(value.derivations2), before, {tree(one), tree(two), one.render_for_report, two.render_for_report}}.to_json
projected = ProjectedCounterexample.new(original.path1 || raise("Missing projection"), original.conflict, original.conflict_symbol, engine)
observations << {"projection", path(projected.path1), path(projected.path2), tree(projected.derivations1), tree(projected.derivations2), projected.derivations1.render_for_report, projected.derivations2.render_for_report, projected.derivations1.same?(projected.derivations1)}.to_json
["path1_item", "path2_item"].each do |method|
  begin
    method == "path1_item" ? projected.path1_item : projected.path2_item
  rescue error
    errors << {"projected-stored", method, error.class.name, error.message, path(projected.path1), path(projected.path2)}.to_json
    next
  end
  raise "Expected stored missing path to fail"
end
fixture.first(2).each do |entry|
  _, states = build(entry["source"].as_s, "lalr")
  state = states.states.find(&.has_conflicts?) || raise "Missing conflict"
  values = MissingCounterexamplePath.new(states).compute(state)
  observations << {"missing-search", entry["name"].as_s, values.map { |model| {model.type.to_s, model.conflict_symbol.number, path(model.path1), path(model.path2)} }}.to_json
end
if ARGV.includes?("--boundaries")
  puts errors.join('\n')
elsif ARGV.includes?("--receipt")
  raise "Native counterexample payload changed" unless observations == File.read_lines("spec/fixtures/counterexample_contracts/oracle.jsonl")
  raise "Native counterexample boundaries changed" unless errors == File.read_lines("spec/fixtures/counterexample_contracts/native-boundaries.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "counterexample-logos" {% else %} "counterexample-native" {% end %}
  count = observations.size + errors.size
  puts({version: 1, tests: [{id: check_id, collected: count, executed: count, passed: count, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
