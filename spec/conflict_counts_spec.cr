require "./spec_helper"
require "./support/conflict_counts"

fixture = JSON.parse(File.read("spec/fixtures/conflict_counts/cases.json"))

describe "Conflict counts and precedence selection" do
  ["lalr", "ielr"].each do |lr_type|
    fixture["counts"].as_a.each do |entry|
      it "counts #{entry["name"].as_s} in #{lr_type}" do
        _, states = ConflictCountCases.build(entry["text"].as_s, lr_type)
        states.sr_conflicts_count.should eq(entry["sr"].as_i)
        states.rr_conflicts_count.should eq(entry["rr"].as_i)
        states.states.sum(&.sr_conflicts.size).should eq(entry["sr_pairs"].as_i)
        states.states.sum(&.rr_conflicts.size).should eq(entry["rr_pairs"].as_i)
        output = IO::Memory.new
        Lrama::Reporter::Conflicts.new.report(output, states)
        output.to_s.scan(/(\d+) shift\/reduce/).sum(&.[1].to_i).should eq(entry["sr"].as_i)
        output.to_s.scan(/(\d+) reduce\/reduce/).sum(&.[1].to_i).should eq(entry["rr"].as_i)
        warning = IO::Memory.new
        Lrama::Warnings::Conflicts.new(Lrama::Logger.new(warning), true).warn(states)
        expected = String.build do |io|
          io << "warning: shift/reduce conflicts: #{entry["sr"].as_i} found\n" if entry["sr"].as_i > 0
          io << "warning: reduce/reduce conflicts: #{entry["rr"].as_i} found\n" if entry["rr"].as_i > 0
          io << "note: rerun with option '-Wcounterexamples' to generate conflict counterexamples\n" if entry["sr"].as_i > 0 || entry["rr"].as_i > 0
        end
        warning.to_s.should eq(expected)
      end
    end

    fixture["resolution"].as_a.each do |entry|
      it "keeps only remaining #{lr_type} conflicts after #{entry["name"].as_s}" do
        _, states = ConflictCountCases.build(entry["text"].as_s, lr_type)
        state = ConflictCountCases.target(states)
        state.sr_conflicts.flat_map(&.symbols).map(&.name).should eq(entry["unresolved"].as_a.map(&.as_s))
        states.sr_conflicts_count.should eq(entry["unresolved"].as_a.map(&.as_s).uniq!.size)
        state.rr_conflicts.size.should eq(entry["rr_pairs"].as_i)
      end
    end

    fixture["discarded"].as_a.each do |entry|
      it "stops comparing discarded #{lr_type} shifts after #{entry["name"].as_s}" do
        grammar, states = ConflictCountCases.build(entry["text"].as_s, lr_type)
        state = ConflictCountCases.target(states)
        token = grammar.find_symbol_by_s_value!("'b'")
        reduces = state.reduces.sort_by { |reduce| reduce.rule.id || -1 }
        state.resolved_conflicts.map { |conflict| {conflict.reduce.rule.id, conflict.which.to_s} }.should eq([{reduces.first.rule.id, entry["resolution"].as_s}])
        shift = state.term_transitions.find { |transition| transition.next_sym == token } || raise "Missing shift"
        shift.not_selected.should be_true
        reduces.first.selected_look_ahead.includes?(token).should eq(entry["resolution"].as_s == "reduce")
        reduces.last.selected_look_ahead.should contain(token)
        state.rr_conflicts.size.should eq(entry["resolution"].as_s == "error" ? 0 : 1)
      end
    end

    fixture["selected"].as_a.each do |entry|
      it "compares only selected #{lr_type} reductions with #{entry["name"].as_s}" do
        grammar, states = ConflictCountCases.build(entry["text"].as_s, lr_type)
        state = ConflictCountCases.target(states)
        token = grammar.find_symbol_by_s_value!("'b'")
        state.reduces.all? { |reduce| reduce.look_ahead.try(&.includes?(token)) }.should be_true
        state.rr_conflicts.flat_map(&.symbols).map(&.name).should eq(entry["rr_symbols"].as_a.map(&.as_s))
        states.rr_conflicts_count.should eq(entry["rr_symbols"].as_a.size)
      end
    end
  end

  it "does not cache counts queried before computation" do
    grammar, _ = ConflictCountCases.build("%%\nstart: expr 'b' | 'a' 'b';\nexpr: 'a' | 'a';\n")
    states = Lrama::States.new(grammar)
    states.sr_conflicts_count.should eq(0)
    states.rr_conflicts_count.should eq(0)
    states.compute
    states.sr_conflicts_count.should eq(1)
    states.rr_conflicts_count.should eq(1)
  end
  it "assigns lookaheads and sources by rule ID for semantically equal rules" do
    grammar, states = ConflictCountCases.build("%%\nstart: expr 'b';\nexpr: 'a' | 'a' | 'a';\n")
    state = states.states.find { |entry| entry.reduces.size == 3 } || raise "Missing duplicate reductions"
    last = state.reduces.last
    state.reduces.first.rule.should eq(last.rule)
    state.reduces.first.rule.id.should_not eq(last.rule.id)
    eof = grammar.eof_symbol!
    state.set_look_ahead(last.rule, [eof])
    state.reduces.first.look_ahead.try(&.map(&.name)).should eq(["'b'"])
    last.look_ahead.should eq([eof])
    sources = {eof => [] of Lrama::State::Action::Goto}
    state.set_look_ahead_sources(last.rule, sources)
    state.reduces.first.look_ahead_sources.should be_nil
    last.look_ahead_sources.should eq(sources)
  end

  it "computes recursive IELR item lookaheads without recursing through predecessor states" do
    _, states = ConflictCountCases.build("%expect 1\n%%\nstart: start start | 'a';\n", "ielr")
    states.sr_conflicts_count.should eq(1)
    states.rr_conflicts_count.should eq(0)
    output = IO::Memory.new
    states.validate!(Lrama::Logger.new(output))
    output.to_s.should eq("")
  end

  it "validates current counts after IELR removes LALR conflicts" do
    text = "%expect 0\n%%\nstart: 'a' first 'd' | 'b' first 'e' | 'a' second 'e' | 'b' second 'd';\nfirst: 'c';\nsecond: 'c';\n"
    _, states = ConflictCountCases.build(text)
    states.rr_conflicts_count.should eq(2)
    states.compute_ielr
    states.rr_conflicts_count.should eq(0)
    output = IO::Memory.new
    states.validate!(Lrama::Logger.new(output))
    output.to_s.should eq("")
  end

  it "logs both exact %expect mismatches before raising a native validation error" do
    _, states = ConflictCountCases.build("%expect 0\n%%\nstart: 'a' 'b' | first 'b' | second 'b' | third 'b';\nfirst: 'a';\nsecond: 'a';\nthird: 'a';\n")
    output = IO::Memory.new
    expect_raises(Lrama::States::ConflictError, "Conflict counts do not match %expect") do
      states.validate!(Lrama::Logger.new(output))
    end
    output.to_s.should eq("error: shift/reduce conflicts: 1 found, 0 expected\nerror: reduce/reduce conflicts: 2 found, 0 expected\n")
  end

  it "permits conflicts without %expect and requires zero reduce/reduce conflicts with it" do
    text = "%%\nstart: first 'b' | second 'b';\nfirst: 'a';\nsecond: 'a';\n"
    output = IO::Memory.new
    _, unchecked = ConflictCountCases.build(text)
    unchecked.validate!(Lrama::Logger.new(output))
    output.to_s.should eq("")
    _, checked = ConflictCountCases.build("%expect 0\n" + text)
    expect_raises(Lrama::States::ConflictError) { checked.validate!(Lrama::Logger.new(output)) }
    output.to_s.should eq("error: reduce/reduce conflicts: 1 found, 0 expected\n")
  end
end
