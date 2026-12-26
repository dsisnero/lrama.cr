require "./deferred/generator_correctness/support"

private def witness_fixture(source : String, lac : Bool = false)
  grammar = DeferredGeneratorCorrectness.lower_y(source)
  states = Lrama::States.new(grammar)
  states.compute
  table = Lrama::TableBuilder.new(states, grammar)
  names = DeferredGeneratorCorrectness.symbol_numbers(grammar).invert
  {grammar, states, DeferredGeneratorCorrectness::ReplayParser.new(table, lac, names)}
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

describe "C3: executable error-state witnesses" do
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

# This deliberately enumerates token strings, with no configuration pruning and
# no use of the reporter's Probe. Implicit EOF is an ordinary real lexer read.
private def enumerate_witnesses(grammar : Lrama::Grammar, states : Lrama::States, lac : Bool, depth : Int32)
  numbers = DeferredGeneratorCorrectness.symbol_numbers(grammar)
  names = numbers.invert
  table = Lrama::TableBuilder.new(states, grammar)
  parser = DeferredGeneratorCorrectness::ReplayParser.new(table, lac, names)
  alphabet = grammar.terms.reject { |term| term.eof_symbol? || term.error_symbol? || term.undef_symbol? }.map { |term| term.number || 0 }
  costs = {} of Tuple(Int32, Int32) => Int32
  queue = [[] of Int32]
  until queue.empty?
    input = queue.shift
    replay = parser.execute(input)
    if state = replay.error_state
      key = {state, replay.unexpected || -1}
      costs[key] = {costs[key]? || Int32::MAX, replay.reads}.min
    end
    if input.size < depth
      alphabet.each { |symbol| queue << input + [symbol] }
    end
  end
  costs
end

private def check_witness_model(source : String, lac : Bool, depth : Int32 = 4)
  grammar, states, _ = witness_fixture(source, lac)
  names = DeferredGeneratorCorrectness.symbol_numbers(grammar)
  parser = DeferredGeneratorCorrectness::ReplayParser.new(Lrama::TableBuilder.new(states, grammar), lac, names.invert)
  analysis = Lrama::Reporter::Errors.new(errors: true).analyze(states)
  analysis.lac.should eq(lac)
  enumerated = enumerate_witnesses(grammar, states, lac, depth)
  reported = {} of Tuple(Int32, Int32) => Int32
  analysis.entries.each do |entry|
    expected = [] of String
    entry.inputs.each do |input|
      replay = parser.execute(input.map { |name| names[name] })
      replay.status.should eq(1)
      replay.error_state.should eq(entry.state_id)
      replay.reads.should eq(input.size)
      expected.concat(replay.expected)
      unexpected = replay.unexpected || -1
      reported[{entry.state_id, unexpected}] = replay.reads
      if cost = enumerated[{entry.state_id, unexpected}]?
        replay.reads.should be <= cost
      end
    end
    entry.expected.sort.should eq(expected.uniq.sort!)
    entry.shortest?.should eq(analysis.complete)
  end
  enumerated.each do |key, cost|
    reported.has_key?(key).should be_true
    reported[key].should eq(cost)
  end
end

describe "C3 configuration search qualification" do
  fixtures = {
    "longer reduce/reduce derivation" => longer_witness_source,
    "shadowed unreachable derivation" => "%token A X Y BAD\n%%\nstart: a X | b X Y;\na: A;\nb: A;\n",
    "nullable"                        => "%token A B BAD\n%%\nstart: maybe B;\nmaybe: %empty | A;\n",
    "cyclic and nullable"             => "%token A B BAD\n%%\nstart: cycle B;\ncycle: %empty | cycle A;\n",
    "growing recursive stack"         => "%token A B BAD\n%%\nstart: nested;\nnested: B | A nested;\n",
    "nonassoc"                        => "%token A OP BAD\n%nonassoc OP\n%%\nstart: expr;\nexpr: A | expr OP expr;\n",
    "resolved shift/reduce"           => "%token A OP BAD\n%left OP\n%%\nstart: expr;\nexpr: A | expr OP expr;\n",
    "error reductions"                => "%token A B BAD\n%on_error_reduce item\n%%\nstart: item B;\nitem: A;\n",
  }
  fixtures.each do |name, source|
    {false, true}.each do |lac|
      it "matches independent bounded enumeration for #{name}, LAC=#{lac}" do
        prefix = lac ? "%define parse.lac full\n" : ""
        check_witness_model(prefix + source, lac)
      end
    end
  end

  it "proves finite search exhaustion and resolves ties by terminal number" do
    grammar, states, _ = witness_fixture(longer_witness_source)
    reporter = Lrama::Reporter::Errors.new(errors: true)
    first = reporter.analyze(states)
    first.complete.should be_true
    first.reasons.should be_empty
    first.entries.all?(&.shortest?).should be_true
    first.entries.map(&.inputs).should eq(reporter.analyze(states).entries.map(&.inputs))
    first.entries.find!(&.state_id.==(0)).inputs.first.should eq(["end of file"])
    enumerate_witnesses(grammar, states, false, 4).size.should eq(first.entries.sum(&.inputs.size))
  end

  it "explicitly reports unknown results and unproved minimality on every search limit" do
    _, states, _ = witness_fixture("%token A B BAD\n%%\nstart: root;\nroot: A A A B;\n")
    {
      {Lrama::Reporter::Errors.new(errors: true, max_tokens: 0), "token limit"},
      {Lrama::Reporter::Errors.new(errors: true, max_configurations: 1), "configuration limit"},
      {Lrama::Reporter::Errors.new(errors: true, max_steps: 1), "reduction/LAC step limit"},
    }.each do |reporter, reason|
      analysis = reporter.analyze(states)
      analysis.complete.should be_false
      analysis.reasons.should contain(reason)
      analysis.entries.none?(&.shortest?).should be_true
      analysis.unreported_states.should_not be_empty
      output = IO::Memory.new
      reporter.report(output, states)
      output.to_s.should contain("search: incomplete")
      output.to_s.should contain("minimality unknown")
      output.to_s.should contain("unknown first-error states")
      output.to_s.should_not contain("search: complete;")
    end
  end

  it "bounds an unbounded recursive stack without claiming unreachability" do
    _, states, _ = witness_fixture(fixtures["growing recursive stack"])
    analysis = Lrama::Reporter::Errors.new(max_tokens: 6).analyze(states)
    analysis.complete.should be_false
    analysis.reasons.should contain("token limit")
  end

  it "rejects invalid analysis limits" do
    expect_raises(ArgumentError) { Lrama::Reporter::Errors.new(max_configurations: 0) }
    expect_raises(ArgumentError) { Lrama::Reporter::Errors.new(max_tokens: -1) }
    expect_raises(ArgumentError) { Lrama::Reporter::Errors.new(max_steps: 0) }
  end
end

describe "C3 replay boundaries" do
  it "uses token reads rather than display-name bytes as its cost" do
    check_witness_model("%token A \"a long alias\" B BAD\n%%\nstart: A B;\n", false)
  end

  it "bounds nonterminating intentional reduction and LAC cycles" do
    {false, true}.each do |lac|
      source = "%token A BAD\n%on_error_reduce cycle\n%%\nstart: cycle A;\ncycle: %empty | cycle;\n"
      source = "%define parse.lac full\n" + source if lac
      _, states, _ = witness_fixture(source, lac)
      analysis = Lrama::Reporter::Errors.new(max_steps: 16).analyze(states)
      analysis.complete.should be_false
      analysis.reasons.should contain("reduction/LAC step limit")
      analysis.entries.none?(&.shortest?).should be_true
    end
  end
end
