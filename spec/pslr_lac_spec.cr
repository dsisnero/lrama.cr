require "./spec_helper"

private def lower_pslr_lac_crg(text : String) : Lrama::Grammar
  file = Lrama::Lexer::GrammarFile.new("pslr_lac.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  grammar
end

private def build_pslr_lac_table(text : String)
  grammar = lower_pslr_lac_crg(text)
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr if grammar.pslr_defined?
  table = Lrama::TableBuilder.new(states, grammar)
  names = {} of Int32 => String
  grammar.symbols.each do |symbol|
    next unless number = symbol.number
    names[number] = symbol.name
  end
  {grammar, table, names}
end

private class LacLexer
  include Lrama::Runtime::Lexer

  def initialize(@symbols : Array(Int32), @eof : Int32)
    @index = 0
  end

  def next_token : Lrama::Runtime::Token
    if symbol = @symbols[@index]?
      @index += 1
      Lrama::Runtime::Token.new(symbol)
    else
      Lrama::Runtime::Token.new(@eof)
    end
  end
end

private class LacProbeParser < Lrama::Runtime::Parser
  getter reduce_count : Int32 = 0

  def initialize(@table : Lrama::TableBuilder, @names : Hash(Int32, String), @lac : Bool)
    super()
  end

  protected def lookahead_correction? : Bool
    @lac
  end

  def yypact : Array(Int32)
    @table.yypact
  end

  def yypgoto : Array(Int32)
    @table.yypgoto
  end

  def yydefact : Array(Int32)
    @table.yydefact
  end

  def yydefgoto : Array(Int32)
    @table.yydefgoto
  end

  def yytable : Array(Int32)
    @table.yytable
  end

  def yycheck : Array(Int32)
    @table.yycheck
  end

  def yyr1 : Array(Int32)
    @table.yyr1
  end

  def yyr2 : Array(Int32)
    @table.yyr2
  end

  def yylast : Int32
    @table.yylast
  end

  def yyntokens : Int32
    @table.yyntokens
  end

  def yypact_ninf : Int32
    @table.yypact_ninf
  end

  def yytable_ninf : Int32
    @table.yytable_ninf
  end

  def yyfinal : Int32
    @table.yyfinal
  end

  def error_symbol : Int32
    @table.error_symbol
  end

  def eof_symbol : Int32
    @table.eof_symbol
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
    @reduce_count += 1
    nil
  end

  protected def token_name(sym : Int32) : String
    @names[sym]? || "token##{sym}"
  end
end

private def run_lac_parse(grammar : Lrama::Grammar, table : Lrama::TableBuilder, names : Hash(Int32, String), lac : Bool, tokens : Array(String))
  symbols = tokens.map { |name| grammar.find_symbol_by_s_value!(name).number || raise "Missing #{name}" }
  parser = LacProbeParser.new(table, names, lac)
  status = parser.parse(LacLexer.new(symbols, table.eof_symbol))
  {status, parser}
end

private def lac_default_reduction_crg : String
  <<-CRG
    grammar LacDefault
      start start
      lr :pslr
      tokens do
        token A : String = "a"
        token B : String = "b"
        token X : String = "x"
        token Y : String = "y"
        token Z : String = "z"
      end
      rule start : String
        | n: n, x: X => x
        | a: A, b: B, y: Y => y
      end
      rule n : String
        | A => "a"
      end
    end
    CRG
end

private def lac_merged_lookahead_crg : String
  <<-CRG
    grammar LacMerge
      start start
      lr :pslr
      tokens do
        token A : String = "a"
        token B : String = "b"
        token C : String = "c"
        token D : String = "d"
        token E : String = "e"
        token X : String = "x"
        token F : String = "f"
      end
      rule start : String
        | A, n: n, D => n
        | B, n: n, E => n
        | A, m: m, F => m
        | B, m: m, F => m
      end
      rule n : String
        | C => "c"
      end
      rule m : String
        | C, X => "x"
      end
    end
    CRG
end

private def lac_nonassoc_crg : String
  <<-CRG
    grammar LacNonassoc
      start start
      lr :pslr
      precedence do
        nonassoc PLUS
      end
      tokens do
        token NUM : String = /[0-9]+/
        token PLUS : String = "+"
      end
      rule start : String
        | e: expr => e
      end
      rule expr : String
        | n: NUM => n
        | l: expr, PLUS, r: expr => l + r
      end
    end
    CRG
end

describe "PSLR lookahead correction (LAC)" do
  it "detects invalid lookahead before a default reduction and reports canonical expected tokens" do
    grammar, table, names = build_pslr_lac_table(lac_default_reduction_crg)

    status, parser = run_lac_parse(grammar, table, names, true, ["A", "Z"])
    status.should eq(1)
    parser.reduce_count.should eq(0)
    parser.diagnostics.map(&.message).should eq(["syntax error, expected one of: B, X"])

    baseline_status, baseline = run_lac_parse(grammar, table, names, false, ["A", "Z"])
    baseline_status.should eq(1)
    baseline.reduce_count.should eq(1)
    baseline.diagnostics.map(&.message).should eq(["syntax error, expected: X"])
  end

  it "prevents merged-state lookahead reductions and reports canonical expected tokens" do
    grammar, table, names = build_pslr_lac_table(lac_merged_lookahead_crg)

    status, parser = run_lac_parse(grammar, table, names, true, ["A", "C", "E"])
    status.should eq(1)
    parser.reduce_count.should eq(0)
    parser.diagnostics.map(&.message).should eq(["syntax error, expected one of: D, X"])

    baseline_status, baseline = run_lac_parse(grammar, table, names, false, ["A", "C", "E"])
    baseline_status.should eq(1)
    baseline.reduce_count.should eq(1)
    baseline.diagnostics.map(&.message).should eq(["syntax error, expected: D"])
  end

  it "reports canonical expected tokens for explicit nonassoc error actions" do
    grammar, table, names = build_pslr_lac_table(lac_nonassoc_crg)

    status, parser = run_lac_parse(grammar, table, names, true, ["NUM", "PLUS", "NUM", "PLUS", "NUM"])
    status.should eq(1)
    parser.reduce_count.should eq(2)
    parser.diagnostics.map(&.message).should eq(["syntax error, expected: YYEOF"])

    baseline_status, baseline = run_lac_parse(grammar, table, names, false, ["NUM", "PLUS", "NUM", "PLUS", "NUM"])
    baseline_status.should eq(1)
    baseline.reduce_count.should eq(2)
    baseline.diagnostics.map(&.message).should eq(["syntax error"])
  end

  it "enables LAC in generated PSLR parsers while keeping LALR parsers unchanged" do
    pslr_grammar, pslr_table, _ = build_pslr_lac_table(lac_default_reduction_crg)
    pslr_source = String.build do |io|
      Lrama::Generator::Crystal.new(pslr_grammar, pslr_table.to_tables, "PslrLacParser").render(io)
    end
    pslr_source.should contain("LAC_ENABLED = true")
    pslr_source.should contain("protected def lookahead_correction? : Bool")

    lalr_text = lac_default_reduction_crg.gsub("lr :pslr", "lr :lalr")
    lalr_grammar, lalr_table, _ = build_pslr_lac_table(lalr_text)
    lalr_source = String.build do |io|
      Lrama::Generator::Crystal.new(lalr_grammar, lalr_table.to_tables, "LalrLacParser").render(io)
    end
    lalr_source.should contain("LAC_ENABLED = false")

    lalr_grammar.define["parse.lac"] = "full"
    opt_in_source = String.build do |io|
      Lrama::Generator::Crystal.new(lalr_grammar, lalr_table.to_tables, "LalrLacParser").render(io)
    end
    opt_in_source.should contain("LAC_ENABLED = true")
  end
end

# Independent C2 review probes: execute real packed tables and record permanent
# reductions. Exploratory LAC must never add events to this trace.
private class ErrorReductionLacProbe < LacProbeParser
  getter events = [] of String

  protected def on_error_reduce_rule(state : Int32) : Int32
    @table.on_error_reduce_rules[state]
  end

  def reduce(rule : Int32, values : Array(Lrama::Runtime::Value), locations : Array(Lrama::Runtime::Location?)) : Lrama::Runtime::Value
    events << "reduce:#{token_name(yyr1[rule])}"
    super
  end

  protected def on_error(token : Lrama::Runtime::Token, expected_tokens : Array(String)?)
    events << "error:#{token_name(token.sym)}"
    super
  end
end

private def review_error_reductions(source : String, tokens : Array(String), lac : Bool = true)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("review.y", source))).parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  table = Lrama::TableBuilder.new(states, grammar)
  names = grammar.symbols.to_h { |symbol| {symbol.number || -1, symbol.name} }
  parser = ErrorReductionLacProbe.new(table, names, lac)
  numbers = tokens.map { |name| grammar.find_symbol_by_s_value!(name).number || raise "Missing #{name}" }
  {parser.parse(LacLexer.new(numbers, table.eof_symbol)), parser}
end

describe "LAC/error-reduction independent review" do
  it "executes chained intentional fallbacks before reporting the error" do
    source = <<-Y
      %token A B C BAD
      %on_error_reduce x y
      %%
      start: y B | y error C | A B;
      y: x | x A;
      x: A;
      Y
    [false, true].each do |lac|
      status, parser = review_error_reductions(source, ["A", "BAD"], lac)
      status.should eq(1)
      parser.events.should eq(["reduce:x", "reduce:y", "error:BAD"])
      parser.diagnostics.map(&.message).should eq(["syntax error, expected: B"])
    end
  end

  it "keeps the LAC recheck through an unconditional intermediate reduction" do
    source = <<-Y
      %token A B C BAD
      %on_error_reduce x
      %%
      start: y B | y error C | A B;
      y: x;
      x: A;
      Y
    status, parser = review_error_reductions(source, ["A", "BAD"])
    status.should eq(1)
    parser.events.should eq(["reduce:x", "reduce:y", "error:BAD"])
    parser.diagnostics.map(&.message).should eq(["syntax error, expected: B"])
  end

  it "rechecks before an ordinary fallback instead of disabling LAC after an intentional one" do
    source = <<-Y
      %token A B C BAD
      %on_error_reduce x
      %%
      start: y B | y error C | A B;
      y: x | x A;
      x: A;
      Y
    status, parser = review_error_reductions(source, ["A", "BAD"])
    status.should eq(1)
    parser.events.should eq(["reduce:x", "error:BAD"])
    parser.diagnostics.map(&.message).should eq(["syntax error, expected one of: A, B"])
  end

  it "keeps an explicit alternative reduction ahead of the intentional fallback" do
    source = <<-Y
      %token A B C BAD
      %on_error_reduce x
      %%
      start: x B | z C | A B;
      x: A;
      z: A;
      Y
    status, parser = review_error_reductions(source, ["A", "C"])
    status.should eq(0)
    parser.events.should eq(["reduce:z", "reduce:start"])
    parser.reduce_count.should eq(2)
    parser.diagnostics.should be_empty
  end
end
