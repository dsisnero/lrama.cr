require "./spec_helper"

private class RuntimeLexer
  include Lrama::Runtime::Lexer

  def initialize(@tokens : Array(Lrama::Runtime::Token), @source : String? = nil)
    @index = 0
  end

  def next_token : Lrama::Runtime::Token
    if token = @tokens[@index]?
      @index += 1
      token
    else
      Lrama::Runtime::Token.new(RuntimeParser::SYM_EOF)
    end
  end

  def diagnostic_source : String?
    @source
  end
end

private class RuntimeParser < Lrama::Runtime::Parser
  YYNTOKENS    =  9
  YYLAST       = 13
  YYTABLE_NINF = -1
  YYTABLE      = [5, 6, 7, 9, 8, 9, 11, 12, 8, 9, 1, 10, 0, 2]
  YYCHECK      = [2, 0, 3, 6, 5, 6, 8, 9, 5, 6, 4, 8, -1, 7]

  YYPACT_NINF = -4
  YYPACT      = [6, -4, 6, 1, -1, 3, -4, -4, 6, 6, -4, -3, -4]
  YYPGOTO     = [-4, -4, -2]

  YYDEFACT  = [2, 4, 0, 0, 0, 0, 1, 3, 0, 0, 7, 5, 6]
  YYDEFGOTO = [0, 3, 4]

  YYR1 = [0, 9, 10, 10, 11, 11, 11, 11]
  YYR2 = [0, 2, 0, 2, 1, 3, 3, 3]

  YYFINAL = 6

  SYM_EMPTY   = -2
  SYM_EOF     =  0
  SYM_ERROR   =  1
  SYM_UNDEF   =  2
  SYM_LF      =  3
  SYM_NUM     =  4
  SYM_PLUS    =  5
  SYM_ASTER   =  6
  SYM_LPAREN  =  7
  SYM_RPAREN  =  8
  SYM_ACCEPT  =  9
  SYM_PROGRAM = 10
  SYM_EXPR    = 11

  def yypact : Array(Int32)
    YYPACT
  end

  def yypgoto : Array(Int32)
    YYPGOTO
  end

  def yydefact : Array(Int32)
    YYDEFACT
  end

  def yydefgoto : Array(Int32)
    YYDEFGOTO
  end

  def yytable : Array(Int32)
    YYTABLE
  end

  def yycheck : Array(Int32)
    YYCHECK
  end

  def yyr1 : Array(Int32)
    YYR1
  end

  def yyr2 : Array(Int32)
    YYR2
  end

  def yylast : Int32
    YYLAST
  end

  def yyntokens : Int32
    YYNTOKENS
  end

  def yypact_ninf : Int32
    YYPACT_NINF
  end

  def yytable_ninf : Int32
    YYTABLE_NINF
  end

  def yyfinal : Int32
    YYFINAL
  end

  def error_symbol : Int32
    SYM_ERROR
  end

  def eof_symbol : Int32
    SYM_EOF
  end

  def error_recovery? : Bool
    false
  end

  def has_locations? : Bool
    false
  end

  def reduce(
    rule : Int32,
    values : Array(Lrama::Runtime::Value),
    locations : Array(Lrama::Runtime::Location?),
  ) : Lrama::Runtime::Value
    nil
  end

  protected def build_repair_token(sym : Int32) : Lrama::Runtime::Token
    Lrama::Runtime::Token.new(sym)
  end
end

private class RuntimeResultParser < RuntimeParser
  def reduce(
    rule : Int32,
    values : Array(Lrama::Runtime::Value),
    locations : Array(Lrama::Runtime::Location?),
  ) : Lrama::Runtime::Value
    42
  end
end

describe Lrama::Runtime::Parser do
  it "parses a basic token stream" do
    tokens = [
      RuntimeParser::SYM_NUM,
      RuntimeParser::SYM_PLUS,
      RuntimeParser::SYM_NUM,
      RuntimeParser::SYM_PLUS,
      RuntimeParser::SYM_NUM,
      RuntimeParser::SYM_LF,
    ].map { |sym| Lrama::Runtime::Token.new(sym) }

    lexer = RuntimeLexer.new(tokens)
    parser = RuntimeParser.new

    parser.parse(lexer).should eq 0
  end

  it "exposes the accepted start value and clears it on reuse" do
    tokens = [
      RuntimeParser::SYM_NUM,
      RuntimeParser::SYM_PLUS,
      RuntimeParser::SYM_NUM,
      RuntimeParser::SYM_LF,
    ].map { |sym| Lrama::Runtime::Token.new(sym) }

    parser = RuntimeResultParser.new
    parser.parse(RuntimeLexer.new(tokens)).should eq 0
    parser.result.should eq 42

    parser.parse(RuntimeLexer.new([Lrama::Runtime::Token.new(RuntimeParser::SYM_UNDEF)])).should eq 1
    parser.result.should be_nil
  end
end

# The calculator tables have no error-token shift. Add one in state zero so
# recovery can be characterized independently of grammar generation.
private class RecoveryParser < RuntimeParser
  def yycheck : Array(Int32)
    checks = super.dup
    checks[7] = SYM_ERROR
    checks
  end

  def error_recovery? : Bool
    true
  end

  def has_locations? : Bool
    true
  end

  def seed_stack(states : Array(Int32))
    @state_stack = states.dup
    @value_stack = Array(Lrama::Runtime::Value).new(states.size - 1, nil)
    @location_stack = Array(Lrama::Runtime::Location?).new(states.size - 1, nil)
  end

  def stack_snapshot
    {@state_stack.dup, @value_stack.size, @location_stack.size}
  end

  def recover_error
    recover_from_error(Lrama::Runtime::Token.new(SYM_UNDEF))
  end

  def synchronize(sym : Int32)
    sync_recovery(@state_stack.last, Lrama::Runtime::Token.new(sym))
  end

  def follow_tokens(state : Int32)
    compute_follow_tokens(state)
  end

  def repair_terms(sym : Int32)
    compute_repair_terms(sym)
  end

  def simulate_token?(states : Array(Int32), sym : Int32)
    process_repairs(states, sym)
  end
end

describe "runtime recovery contracts" do
  it "shifts an error token without popping a recoverable state" do
    parser = RecoveryParser.new
    parser.seed_stack([0])
    parser.recover_error.should eq(12)
    parser.stack_snapshot.should eq({[0], 0, 0})
  end

  it "pops state, value, and location stacks together during panic recovery" do
    parser = RecoveryParser.new
    parser.seed_stack([0, 1])
    parser.recover_error.should eq(12)
    parser.stack_snapshot.should eq({[0], 0, 0})
  end

  it "exhausts unrecoverable stacks" do
    parser = RecoveryParser.new
    parser.seed_stack([1])
    parser.recover_error.should be_nil
    parser.stack_snapshot.should eq({[] of Int32, 0, 0})
  end

  it "commits stack truncation only when synchronization finds a shift" do
    parser = RecoveryParser.new
    parser.seed_stack([0, 1])
    parser.synchronize(RuntimeParser::SYM_NUM).should eq(1)
    parser.stack_snapshot.should eq({[0], 0, 0})

    parser.seed_stack([0, 1])
    parser.synchronize(100).should be_nil
    parser.stack_snapshot.should eq({[0, 1], 1, 1})
  end

  it "reports shifts and the existing default-reduction follow fallback" do
    parser = RecoveryParser.new
    parser.follow_tokens(0).should eq(["token#4", "token#7"])
    parser.follow_tokens(1).should eq(["';'", "'}'", "')'"])
  end

  it "simulates direct shifts and default reductions on a separate stack" do
    parser = RecoveryParser.new
    states = [0]
    parser.simulate_token?(states, RuntimeParser::SYM_NUM).should be_true
    # Source yy_process_repairs drains default reductions after consuming NUM.
    states.should eq([0, 4])
    parser.simulate_token?(states, RuntimeParser::SYM_PLUS).should be_true
    states.should eq([0, 4, 8])
  end

  it "returns no insertions for a shiftable lookahead and bounds failed searches" do
    parser = RecoveryParser.new
    parser.seed_stack([0])
    parser.repair_terms(RuntimeParser::SYM_NUM).should eq([] of Int32)
    parser.repair_terms(100).should be_nil
    parser.stack_snapshot.should eq({[0], 0, 0})
  end
end

private class RuntimeCallbackParser < RuntimeParser
  getter callbacks = 0

  protected def on_error(token : Lrama::Runtime::Token)
    @callbacks += 1
  end

  def expected(state : Int32)
    expected_tokens(state)
  end

  def yytable : Array(Int32)
    table = super.dup
    table[10] = yytable_ninf
    table
  end
end

private class RuntimeLocationParser < RecoveryParser
  def seed_locations(locations : Array(Lrama::Runtime::Location?))
    @location_stack = locations
  end

  def merged(locations : Array(Lrama::Runtime::Location?))
    reduce_location(1, locations)
  end
end

private class PredicateDiagnosticParser < RuntimeParser
  def fail_predicate(message : String?, token : Lrama::Runtime::Token?)
    on_predicate_failure(1, message, token)
  end
end

private class ExpectedDiagnosticParser < RuntimeParser
  def emit_syntax_error(token : Lrama::Runtime::Token, expected : Array(String)?)
    on_error(token, expected)
  end
end

describe "runtime parse lifecycle and locations" do
  it "reports fail-fast errors once through the supplied callback" do
    parser = RuntimeCallbackParser.new
    parser.parse(RuntimeLexer.new([Lrama::Runtime::Token.new(RuntimeParser::SYM_UNDEF)])).should eq(1)
    parser.callbacks.should eq(1)
    parser.diagnostics.size.should eq(1)
  end

  it "records expected-token notes while preserving syntax error messages" do
    parser = ExpectedDiagnosticParser.new
    parser.emit_syntax_error(Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM), ["A", "B"])
    diagnostic = parser.diagnostics.first
    diagnostic.message.should eq("syntax error, expected one of: A, B")
    diagnostic.notes.should eq(["expected one of: A, B"])

    parser.diagnostics.clear
    parser.emit_syntax_error(Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM), ["A"])
    diagnostic = parser.diagnostics.first
    diagnostic.message.should eq("syntax error, expected: A")
    diagnostic.notes.should eq(["expected: A"])
  end

  it "clears earlier diagnostics when the same parser starts another parse" do
    parser = RuntimeParser.new
    parser.parse(RuntimeLexer.new([Lrama::Runtime::Token.new(RuntimeParser::SYM_UNDEF)])).should eq(1)
    parser.diagnostics.size.should eq(1)
    parser.parse(RuntimeLexer.new([] of Lrama::Runtime::Token)).should eq(0)
    parser.diagnostics.should be_empty
  end

  it "excludes explicit error cells from expected token diagnostics" do
    parser = RuntimeCallbackParser.new
    parser.expected(0).should eq(["token#7"])
  end

  it "attaches codespan labels from token byte ranges and renders source snippets" do
    source = "ok\n?"
    token = Lrama::Runtime::Token.new(
      RuntimeParser::SYM_UNDEF,
      location: Lrama::Runtime::Location.new(2, 1, 2, 2),
      byte_start: 3,
      byte_end: 4
    )
    parser = RuntimeParser.new
    parser.parse(RuntimeLexer.new([token], source)).should eq(1)

    diagnostic = parser.diagnostics.first
    diagnostic.labels.size.should eq(1)
    label = diagnostic.labels.first
    label.range.should eq(3...4)
    label.message.should eq("unexpected token#2")

    rendered = parser.render_diagnostics("input.txt")
    rendered.should contain("error: syntax error")
    rendered.should contain("┌─ input.txt:2:1")
    rendered.should contain("2 │ ?")
    rendered.should contain("^ unexpected token#2")

    io = IO::Memory.new
    parser.emit_diagnostics(io, "input.txt")
    io.to_s.should eq(rendered)
  end

  it "derives byte ranges from runtime locations for custom lexers" do
    source = "é\n  ?"
    token = Lrama::Runtime::Token.new(
      RuntimeParser::SYM_UNDEF,
      location: Lrama::Runtime::Location.new(2, 3, 2, 4)
    )
    parser = RuntimeParser.new
    parser.parse(RuntimeLexer.new([token], source)).should eq(1)

    label = parser.diagnostics.first.labels.first
    label.range.should eq(5...6)
    parser.render_diagnostics("input.txt").should contain("input.txt:2:3")
  end

  it "adds coded action diagnostics with labels, notes and byte spans" do
    parser = RuntimeParser.new
    valid = [
      Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM, 1),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_PLUS, "+"),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM, 2),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_LF, "\n"),
    ]
    parser.parse(RuntimeLexer.new(valid, "ok\nBAD")).should eq(0)

    diagnostic = parser.report_error(
      "custom failure",
      code: "E100",
      label: "bad span",
      note: "first note",
      notes: ["second note"],
      byte_range: 3...6
    )
    diagnostic.severity.should eq(Codespan::Reporting::Severity::Error)
    diagnostic.code.should eq("E100")
    diagnostic.message.should eq("custom failure")
    diagnostic.notes.should eq(["first note", "second note"])
    diagnostic.labels.size.should eq(1)
    diagnostic.labels.first.range.should eq(3...6)
    diagnostic.labels.first.message.should eq("bad span")
    parser.diagnostics.last.should eq(diagnostic)

    rendered = parser.render_diagnostics("action.txt")
    rendered.should contain("error[E100]: custom failure")
    rendered.should contain("^ bad span")
    rendered.should contain("= first note")
    rendered.should contain("= second note")
  end

  it "resolves action diagnostic labels from tokens and locations" do
    parser = RuntimeParser.new
    valid = [
      Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM, 1),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_PLUS, "+"),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM, 2),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_LF, "\n"),
    ]
    parser.parse(RuntimeLexer.new(valid, "1+2\n")).should eq(0)

    token = Lrama::Runtime::Token.new(RuntimeParser::SYM_UNDEF, byte_start: 1, byte_end: 2)
    from_token = parser.report_error("token issue", token: token)
    from_token.labels.first.range.should eq(1...2)
    from_token.labels.first.message.should eq("unexpected token#2")

    location = Lrama::Runtime::Location.new(1, 3, 1, 4)
    from_location = parser.report_error("location issue", location: location)
    from_location.labels.first.range.should eq(2...3)
    from_location.labels.first.message.should eq("location issue")
  end

  it "renders diagnostics with the supplied Codespan display style" do
    source = "ok\n?"
    token = Lrama::Runtime::Token.new(
      RuntimeParser::SYM_UNDEF,
      location: Lrama::Runtime::Location.new(2, 1, 2, 2),
      byte_start: 3,
      byte_end: 4
    )
    parser = RuntimeParser.new
    parser.parse(RuntimeLexer.new([token], source)).should eq(1)

    config = Codespan::Reporting::Term::Config.new(
      display_style: Codespan::Reporting::Term::DisplayStyle::Short
    )
    output = parser.render_diagnostics("input.txt", config)
    output.should eq("input.txt:2:1: error: syntax error\n")
  end

  it "labels predicate failures with the supplied lookahead token" do
    parser = PredicateDiagnosticParser.new
    valid = [
      Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM, 1),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_PLUS, "+"),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM, 2),
      Lrama::Runtime::Token.new(RuntimeParser::SYM_LF, "\n"),
    ]
    parser.parse(RuntimeLexer.new(valid, "1+2\n")).should eq(0)
    parser.diagnostics.clear

    token = Lrama::Runtime::Token.new(RuntimeParser::SYM_NUM, 1, byte_start: 0, byte_end: 1)
    parser.fail_predicate("guard rejected value", token)

    diagnostic = parser.diagnostics.first
    diagnostic.message.should eq("guard rejected value")
    diagnostic.labels.size.should eq(1)
    diagnostic.labels.first.range.should eq(0...1)
    diagnostic.labels.first.message.should eq("guard rejected value")
  end

  it "anchors an empty reduction at the previous symbol's endpoint" do
    parser = RuntimeLocationParser.new
    parser.seed_stack([0, 1])
    parser.seed_locations([Lrama::Runtime::Location.new(2, 3, 5, 7)] of Lrama::Runtime::Location?)
    location = parser.merged([] of Lrama::Runtime::Location?) || raise "Missing point location"
    location.should eq(Lrama::Runtime::Location.new(5, 7, 5, 7))
    parser.merged([Lrama::Runtime::Location.new(2, 3, 2, 5), Lrama::Runtime::Location.new(4, 1, 4, 2)] of Lrama::Runtime::Location?).should eq(Lrama::Runtime::Location.new(2, 3, 4, 2))
  end
end

describe "parse-result ergonomics" do
  it "returns acceptance, value and diagnostics together" do
    parser = RuntimeResultParser.new
    tokens = [RuntimeParser::SYM_NUM, RuntimeParser::SYM_LF].map { |sym| Lrama::Runtime::Token.new(sym) }
    outcome = parser.parse_result(RuntimeLexer.new(tokens, "42\n"))
    outcome.status.should eq(0)
    outcome.accepted?.should be_true
    outcome.success?.should be_true
    outcome.value.should eq(42)
    outcome.diagnostics.should be_empty
    outcome.diagnostic_source.should eq("42\n")
  end

  it "distinguishes an accepted nil value from rejection" do
    parser = RuntimeParser.new
    outcome = parser.parse_result(RuntimeLexer.new([] of Lrama::Runtime::Token))
    outcome.accepted?.should be_true
    outcome.success?.should be_true
    outcome.value.should be_nil
  end

  it "retains rejection diagnostics after parser reuse" do
    parser = RuntimeResultParser.new
    bad = parser.parse_result(RuntimeLexer.new([Lrama::Runtime::Token.new(RuntimeParser::SYM_UNDEF)], "?"))
    bad.status.should eq(1)
    bad.accepted?.should be_false
    bad.success?.should be_false
    bad.value.should be_nil
    message = bad.diagnostics.first.message
    parser.parse(RuntimeLexer.new([] of Lrama::Runtime::Token)).should eq(0)
    bad.diagnostics.size.should eq(1)
    bad.diagnostics.first.message.should eq(message)
    bad.diagnostic_source.should eq("?")
  end
end
