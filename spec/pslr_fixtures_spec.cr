require "./spec_helper"

private def pslr_fixture_path(name : String) : String
  File.join(__DIR__, "fixtures", "pslr", "#{name}.crg")
end

private def load_pslr_fixture(name : String)
  path = pslr_fixture_path(name)
  text = File.read(path)
  file = Lrama::Lexer::GrammarFile.new(path, text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr
  table = Lrama::TableBuilder.new(states, grammar)
  accepts = states.scanner_accepts || raise "Missing scanner accepts for #{name}"
  {grammar, states, table, accepts}
end

private def fixture_token_number(grammar : Lrama::Grammar, name : String) : Int32
  grammar.find_symbol_by_s_value!(name).number || raise "Missing #{name}"
end

private def fixture_state_with_profile(states : Lrama::States, table : Lrama::TableBuilder, tokens : Array(Int32))
  states.states.find { |state| table.state_token_profiles[state.id] == tokens } || raise "Missing profile #{tokens}"
end

private def pslr_fixture_report(states : Lrama::States) : String
  output = IO::Memory.new
  Lrama::Reporter::Pslr.new(pslr: true).report(output, states)
  output.to_s
end

describe "upstream PSLR fixtures" do
  it "matches template argument list parser rows and reports scanner metrics" do
    grammar, states, table, accepts = load_pslr_fixture("template_argument_lists")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    states.pslr_lexical_inadequacies.none?(&.unresolved?).should be_true
    accepts.conflicts.should be_empty

    rangle = fixture_token_number(grammar, "RANGLE")
    rshift = fixture_token_number(grammar, "RSHIFT")
    layout = fixture_token_number(grammar, "YYLAYOUT")
    rangle_state = fixture_state_with_profile(states, table, [rangle, layout].sort)
    rshift_state = states.states.find do |state|
      profile = table.state_token_profiles[state.id]
      profile.includes?(rshift) && !profile.includes?(rangle)
    end || raise "Missing RSHIFT state"
    angle_scanner = accepts.dfa_state_for("INITIAL", ">") || raise "Missing > scanner state"
    rshift_scanner = accepts.dfa_state_for("INITIAL", ">>") || raise "Missing >> scanner state"
    accepts.token(rangle_state.id, "INITIAL", angle_scanner).should eq("RANGLE")
    accepts.token(rangle_state.id, "INITIAL", rshift_scanner).should be_nil
    accepts.token(rshift_state.id, "INITIAL", rshift_scanner).should eq("RSHIFT")

    report = pslr_fixture_report(states)
    report.should contain("PSLR Scanner Metrics")
    report.should contain("accepting columns:")
    report.should contain("layout cells: #{accepts.layout_count}")
  end

  it "matches chained shift and template contexts" do
    grammar, states, table, accepts = load_pslr_fixture("shift_chain")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts.conflicts.should be_empty
    rangle = fixture_token_number(grammar, "RANGLE")
    rshift = fixture_token_number(grammar, "RSHIFT")
    layout = fixture_token_number(grammar, "YYLAYOUT_WS")
    rangle_state = fixture_state_with_profile(states, table, [rangle, layout].sort)
    rshift_state = fixture_state_with_profile(states, table, [rshift, layout].sort)
    angle_scanner = accepts.dfa_state_for("INITIAL", ">") || raise "Missing > scanner state"
    rshift_scanner = accepts.dfa_state_for("INITIAL", ">>") || raise "Missing >> scanner state"
    accepts.token(rangle_state.id, "INITIAL", angle_scanner).should eq("RANGLE")
    accepts.token(rshift_state.id, "INITIAL", rshift_scanner).should eq("RSHIFT")
    accepts.fallback_token("INITIAL", rshift_scanner).should eq("RSHIFT")
  end

  it "matches mixed keyword, identifier, template and shift contexts" do
    grammar, states, table, accepts = load_pslr_fixture("mixed_context")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts.conflicts.should be_empty
    if_number = fixture_token_number(grammar, "IF")
    id_number = fixture_token_number(grammar, "ID")
    layout = fixture_token_number(grammar, "YYLAYOUT_WS")
    if_state = fixture_state_with_profile(states, table, [if_number, layout].sort)
    id_state = fixture_state_with_profile(states, table, [id_number, layout].sort)
    if_scanner = accepts.dfa_state_for("INITIAL", "if") || raise "Missing if scanner state"
    accepts.token(if_state.id, "INITIAL", if_scanner).should eq("IF")
    accepts.token(id_state.id, "INITIAL", if_scanner).should eq("ID")
    report = pslr_fixture_report(states)
    report.should contain("distinct profiles: #{accepts.distinct_profile_count}")
    report.should contain("split cores:")
  end

  it "matches layout comment rows and report metrics" do
    _grammar, states, _table, accepts = load_pslr_fixture("layout_comment")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts.conflicts.should be_empty
    accepts.layout_count.should be >= 2
    start_state = states.states.first
    comment = accepts.dfa_state_for("INITIAL", "/* comment */") || raise "Missing comment scanner state"
    entry = accepts.entry(start_state.id, "INITIAL", comment) || raise "Missing comment entry"
    entry.layout?.should be_true
    entry.token.should eq("YYLAYOUT_COMMENT")
    report = pslr_fixture_report(states)
    report.should contain("layout cells: #{accepts.layout_count}")
    report.should contain("complete conflicts: 0")
  end

  it "matches fallback precedence fixture row decisions" do
    _grammar, states, _table, accepts = load_pslr_fixture("fallback_precedence")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts.conflicts.should be_empty
    {
      "/*a*/" => "COM",
      "ab"    => "B",
      "@"     => "PB",
      "cd"    => "IB",
      "~"     => "CYC_A",
      "z"     => "ZA",
      "non-"  => "NON",
    }.each do |lexeme, token|
      scanner_state = accepts.dfa_state_for("INITIAL", lexeme) || raise "Missing #{lexeme.inspect} scanner state"
      accepts.fallback_token("INITIAL", scanner_state).should eq(token), lexeme
    end
  end

  it "uses path-dependent fallback profiles instead of the flat fallback row" do
    _grammar, states, _table, accepts = load_pslr_fixture("fallback_profiles")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts.conflicts.should be_empty
    accepts.path_dependent_fallback?.should be_true
    accepts.fallback_profile_count("INITIAL").should be > 1
    ab_state = accepts.dfa_state_for("INITIAL", "ab") || raise "Missing ab scanner state"
    accepts.fallback_token("INITIAL", ab_state).should eq("B")
    report = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true, states: true).report(report, states)
    report.to_s.should contain("Fallback: starts in profile 0")
    report.to_s.should contain("profile 0:")
  end

  it "matches upstream layout comment and trailing EOF layout expectations" do
    _grammar, states, _table, accepts = load_pslr_fixture("layout_comments")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts.conflicts.should be_empty
    comments = accepts.dfa_state_for("INITIAL", "// comment") || raise "Missing line comment scanner state"
    entry = accepts.entry(states.states.first.id, "INITIAL", comments) || raise "Missing comment entry"
    entry.layout?.should be_true
    entry.token.should eq("YYLAYOUT_LINE")
  end

  it "keeps token action fixture valid and reportable" do
    _grammar, states, _table, accepts = load_pslr_fixture("token_action")
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts.conflicts.should be_empty
    pslr_fixture_report(states).should contain("PSLR Scanner Metrics")
  end
end
