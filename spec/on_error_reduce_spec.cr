require "./spec_helper"

private def parse_on_error_y(source : String) : Lrama::Grammar
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("on_error.y", source))).parse
  grammar.prepare
  grammar.validate!
  grammar
end

private def parse_on_error_crg(source : String) : Lrama::Grammar
  file = Lrama::Lexer::GrammarFile.new("on_error.crg", source)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  grammar
end

private def on_error_states(grammar : Lrama::Grammar) : Lrama::States
  states = Lrama::States.new(grammar)
  states.compute
  states
end

describe "on_error_reduce declarations" do
  it "parses %on_error_reduce groups and orders later declarations higher" do
    grammar = parse_on_error_y(<<-Y)
      %token A
      %on_error_reduce first second
      %on_error_reduce later
      %%
      start: root ;
      root: A ;
      first: A ;
      second: A ;
      later: A ;
      Y

    grammar.on_error_reduces.map { |entry| {entry.id.s_value, entry.priority} }.should eq([
      {"first", 0},
      {"second", 0},
      {"later", 1},
    ])
    first = grammar.symbols.find!(&.name.==("first"))
    second = grammar.symbols.find!(&.name.==("second"))
    later = grammar.symbols.find!(&.name.==("later"))
    first.on_error_reduce_priority.should eq(0)
    second.on_error_reduce_priority.should eq(0)
    later.on_error_reduce_priority.should eq(1)
  end

  it "parses .crg on_error_reduce directives with group priority" do
    grammar = parse_on_error_crg(<<-CRG)
      grammar OnErrorCrg
        start start
        tokens do
          token A : String = "a"
        end
        on_error_reduce first, second
        on_error_reduce later
        rule start : String
          | A => "root"
        end
        rule first : String
          | A => "first"
        end
        rule second : String
          | A => "second"
        end
        rule later : String
          | A => "later"
        end
      end
      CRG

    grammar.on_error_reduces.map { |entry| {entry.id.s_value, entry.priority} }.should eq([
      {"first", 0},
      {"second", 0},
      {"later", 1},
    ])
    grammar.symbols.find!(&.name.==("first")).on_error_reduce_priority.should eq(0)
    grammar.symbols.find!(&.name.==("later")).on_error_reduce_priority.should eq(1)
  end

  it "rejects unknown symbols and terminals" do
    unknown = <<-Y
      %token A
      %on_error_reduce missing
      %%
      start: A ;
      Y
    expect_raises(ParseError) { parse_on_error_y(unknown) }.message.to_s.should contain("on_error_reduce symbol missing is not defined")

    terminal = <<-Y
      %token A
      %on_error_reduce A
      %%
      start: A ;
      Y
    expect_raises(ParseError) { parse_on_error_y(terminal) }.message.to_s.should contain("on_error_reduce symbol A is a terminal")
  end

  it "selects the highest-priority on-error reduction and uses it as table fallback" do
    source = <<-Y
      %token A B C BAD
      %on_error_reduce a
      %on_error_reduce b
      %%
      start: a | b ;
      a: A ;
      b: A ;
      Y
    grammar = parse_on_error_y(source)
    states = on_error_states(grammar)
    state = states.states.find! { |candidate| candidate.reduces.any? { |reduce| reduce.rule.lhs.try(&.name) == "b" && reduce.rule.rhs.try(&.size) == 1 } }
    rule = state.on_error_reduce_rule || raise "Missing on_error_reduce_rule"
    rule.lhs.try(&.name).should eq("b")
    builder = Lrama::TableBuilder.new(states, grammar)
    tables = builder.to_tables
    tables.yydefact[state.id].should eq((rule.id || 0) + 1)
    builder.on_error_reduce_rules[state.id].should eq((rule.id || 0) + 1)
    tables.on_error_reduce_rules.should eq(builder.on_error_reduce_rules)
    builder.on_error_reduce_rules.each_with_index do |value, index|
      candidate = states.states[index]
      if candidate.on_error_reduce_rule
        value.should be > 0
      else
        value.should eq(0)
      end
    end

    no_directive = parse_on_error_y(<<-Y)
      %token A B C BAD
      %%
      start: a | b ;
      a: A ;
      b: A ;
      Y
    no_states = on_error_states(no_directive)
    no_state = no_states.states.find! { |candidate| candidate.reduces.any? { |reduce| reduce.rule.lhs.try(&.name) == "b" && reduce.rule.rhs.try(&.size) == 1 } }
    no_state.on_error_reduce_rule.should be_nil
    no_builder = Lrama::TableBuilder.new(no_states, no_directive)
    no_tables = no_builder.to_tables
    no_tables.yydefact[no_state.id].should eq(0)
    no_builder.on_error_reduce_rules[no_state.id].should eq(0)
    no_tables.on_error_reduce_rules.all?(&.==(0)).should be_true
  end

  it "warns when an on_error_reduce symbol never selects a state reduction" do
    grammar = parse_on_error_y(<<-Y)
      %token A
      %on_error_reduce unused
      %%
      start: A ;
      unused: A ;
      Y
    states = on_error_states(grammar)
    output = IO::Memory.new
    warnings = Lrama::Warnings.new(Lrama::Logger.new(output), true)
    warnings.warn(grammar, states)
    output.to_s.should contain("on_error_reduce symbol unused")
  end
end

describe "error-state report" do
  it "enumerates reachable error states with shortest triggering inputs" do
    grammar = parse_on_error_y(<<-Y)
      %token A B C
      %%
      start: A B ;
      Y
    states = on_error_states(grammar)
    reporter = Lrama::Reporter::Errors.new(errors: true)
    entries = reporter.entries(states)
    entries.should_not be_empty

    start_entry = entries.find { |entry| entry.state_id == 0 } || raise "Missing start error state"
    start_entry.expected.should eq(["A"])
    start_entry.unexpected.should contain("B")
    start_entry.unexpected.should contain("C")
    start_entry.inputs.should contain(["B"])
    start_entry.inputs.should contain(["C"])

    after_a = entries.find(&.inputs.includes?(["A", "C"])) || raise "Missing state after A"
    after_a.expected.should eq(["B"])
    after_a.unexpected.should contain("A")
    after_a.unexpected.should contain("C")

    output = IO::Memory.new
    reporter.report(output, states)
    text = output.to_s
    text.should contain("Reachable Error States")
    text.should contain("State 0")
    text.should contain("expected: A")
    text.should contain("input: B")
    text.should contain("input: A C")
  end

  it "writes error-state reports through the CLI --report=errors option" do
    directory = "temp/on-error-reduce/#{Process.pid}-#{Random.rand(1_000_000)}"
    Dir.mkdir_p(directory)
    grammar = "#{directory}/sample.y"
    output = "#{directory}/parser.cr"
    report = "#{directory}/errors.output"
    File.write(grammar, <<-Y)
      %token A B C
      %%
      start: A B ;
      Y

    status = Lrama::CLI.run(
      ["--report=errors", "--report-file=#{report}", "-o", output, grammar],
      IO::Memory.new,
      IO::Memory.new
    )
    status.should eq(0)
    File.exists?(output).should be_true
    text = File.read(report)
    text.should contain("Reachable Error States")
    text.should contain("State 0")
    text.should contain("input: B")
    text.should contain("input: A C")
  end

  it "parses --report=errors and the list-errors alias without enabling in --report=all" do
    errors = Lrama::OptionParser.parse(["--report=errors", "spec/fixtures/analysis_reports/split.y"])
    errors.report_opts.should eq({:grammar => true, :errors => true})
    errors.y.close

    aliased = Lrama::OptionParser.parse(["--report=list-errors", "spec/fixtures/analysis_reports/split.y"])
    aliased.report_opts.should eq({:grammar => true, :errors => true})
    aliased.y.close

    all = Lrama::OptionParser.parse(["--report=all", "spec/fixtures/analysis_reports/split.y"])
    all.report_opts.try(&.has_key?(:errors)).should be_false
    all.y.close
  end
end
