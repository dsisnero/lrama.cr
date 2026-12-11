require "./spec_helper"
require "./support/conflict_counts"

require "./support/state_materialization"

describe "State lookahead materialization" do
  it "reuses private cached conversions through bitmap mutation and lookahead rebuilding" do
    grammar, states = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
    positions = grammar.terms.last(2).map { |term| term.number || raise "Missing number" }
    bitmap = Lrama::Bitmap.from_array(positions.reverse)
    states.materialize_for_spec(bitmap)
    states.materialize_for_spec(Lrama::Bitmap::Bitmap.new)
    before = states.materialization_cache_ids_for_spec
    states.materialize_for_spec(Lrama::Bitmap.from_array(positions)).clear
    bitmap.clear
    states.materialize_for_spec(bitmap).clear
    bitmap.concat(positions)
    states.materialize_for_spec(bitmap)
    states.rebuild_lookaheads_for_spec
    states.materialization_cache_ids_for_spec.should eq(before)
  end

  it "orders symbols by number and preserves symbol identity" do
    grammar, states = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
    terms = grammar.terms.last(2)
    result = states.materialize_for_spec(Lrama::Bitmap.from_array(terms.map { |term| term.number || raise "Missing number" }.reverse!))
    result.should eq(terms)
    result.zip(terms).each { |actual, expected| actual.same?(expected).should be_true }
  end

  it "isolates empty results and results with equal bitmap contents" do
    grammar, states = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
    empty = Lrama::Bitmap::Bitmap.new
    states.materialize_for_spec(empty).push(grammar.eof_symbol!)
    states.materialize_for_spec(empty).should be_empty
    terms = grammar.terms.last(2)
    bitmap = Lrama::Bitmap.from_array(terms.map { |term| term.number || raise "Missing number" })
    first = states.materialize_for_spec(bitmap)
    first.clear
    states.materialize_for_spec(bitmap.dup).should eq(terms)
  end

  it "snapshots keys when the input bitmap changes and later returns to prior contents" do
    grammar, states = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
    terms = grammar.terms.last(2)
    bitmap = Lrama::Bitmap.from_array(terms.map { |term| term.number || raise "Missing number" })
    original = states.materialize_for_spec(bitmap)
    bitmap.delete(terms.first.number || raise "Missing number")
    states.materialize_for_spec(bitmap).should eq([terms.last])
    original.should eq(terms)
    bitmap << (terms.first.number || raise "Missing number")
    states.materialize_for_spec(bitmap).should eq(terms)
  end

  it "keeps identical positions in different grammars isolated" do
    grammar, states = ConflictCountCases.build("%%\nstart: 'a' 'b';\n")
    other_grammar, other = ConflictCountCases.build("%%\nstart: 'x' 'y';\n")
    bitmap = Lrama::Bitmap.from_array(grammar.terms.last(2).map { |term| term.number || raise "Missing number" })
    states.materialize_for_spec(bitmap).should eq(grammar.terms.last(2))
    result = other.materialize_for_spec(bitmap)
    result.should eq(other_grammar.terms.last(2))
    result.first.same?(grammar.terms.last(2).first).should be_false
  end

  it "rebuilds projections after callers mutate returned arrays" do
    _, states = ConflictCountCases.build("%token A B\n%%\nstart: seq B | seq A;\nseq: A | %empty;\n")
    direct = states.direct_read_sets
    read = states.read_sets
    follow = states.follow_sets
    la = states.la
    expected = {direct, read, follow, la}
    states.direct_read_sets.each_value(&.clear)
    states.read_sets.each_value(&.clear)
    states.follow_sets.each_value(&.clear)
    states.la.each_value { |rules| rules.each_value(&.clear) }
    {states.direct_read_sets, states.read_sets, states.follow_sets, states.la}.should eq(expected)
    states.rebuild_lookaheads_for_spec
    {states.direct_read_sets, states.read_sets, states.follow_sets, states.la}.should eq(expected)
  end
end

describe "Materialized reduction and follow ownership" do
  it "keeps cached values intact after reduction and IELR follow arrays are mutated" do
    _, states = ConflictCountCases.build("%token A B\n%%\nstart: seq B | seq A;\nseq: A | %empty;\n", "ielr")
    reductions = states.states.flat_map(&.reduces).compact_map(&.look_ahead).reject(&.empty?)
    always = states.states.flat_map(&.always_follows.values).reject(&.empty?)
    follows = states.states.flat_map(&.goto_follows.values).reject(&.empty?)
    [reductions, always, follows].each do |arrays|
      arrays.should_not be_empty
      arrays.each do |array|
        original = array.dup
        positions = original.map { |term| term.number || raise "Missing number" }
        array.clear
        states.materialize_for_spec(Lrama::Bitmap.from_array(positions)).should eq(original)
      end
    end
  end
end
