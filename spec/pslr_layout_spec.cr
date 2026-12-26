require "./spec_helper"

private def lower_pslr_layout_crg(text : String) : Lrama::Grammar
  file = Lrama::Lexer::GrammarFile.new("pslr_layout.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  grammar
end

private def pslr_layout_states(grammar : Lrama::Grammar) : Lrama::States
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr
  states
end

private def layout_comment_crg(precedence : Bool = true) : String
  template = <<-'CRG'
    grammar PslrLayoutComment
      start start
      lr :pslr
      tokens do
        token ID : String = /[a-zA-Z][a-zA-Z0-9_]*/
        token DIV : String = "/"
        token SEMI : String = ";"
        token YYLAYOUT_COMMENT : String = /\/\*([^*]|\*+[^*\/])*\*+\//
        token YYLAYOUT_WS : String = /[ \t\r\n]+/
    __PREC__
      end
      rule start : String
        | ID, DIV, ID, SEMI => "ok"
      end
    end
    CRG
  template.sub("__PREC__", precedence ? "lex_prec DIV -~ YYLAYOUT_COMMENT" : "")
end

describe "PSLR named layout tokens" do
  it "auto-detects YYLAYOUT-prefixed token declarations as layout tokens" do
    text = <<-'CRG'
      grammar PslrNamedLayout
        start start
        lr :pslr
        tokens do
          token YYLAYOUT_WS : String = /[ \t]+/
          token A : String = "a"
        end
        rule start : String
          | A => "a"
        end
      end
      CRG
    grammar = lower_pslr_layout_crg(text)
    spec = grammar.lexer_spec || raise "Missing lexer spec"
    layout = spec.token_patterns.find! { |pattern| pattern.name == "YYLAYOUT_WS" }
    layout.kind.should eq(:layout)
    layout.layout?.should be_true
    layout.token?.should be_false

    layout_number = grammar.find_symbol_by_s_value!("YYLAYOUT_WS").number || raise "Missing YYLAYOUT_WS"
    states = pslr_layout_states(grammar)
    table = Lrama::TableBuilder.new(states, grammar)
    table.state_token_profiles.each do |profile|
      profile.includes?(layout_number).should be_true
    end
    accepts = states.scanner_accepts || raise "Missing scanner accepts"
    start_state = states.states.first
    space = accepts.dfa_state_for("INITIAL", " ") || raise "Missing space scanner state"
    entry = accepts.entry(start_state.id, "INITIAL", space) || raise "Missing layout entry"
    entry.layout?.should be_true
    entry.token.should eq("YYLAYOUT_WS")
  end

  it "rejects layout tokens in grammar rules" do
    text = <<-CRG
      grammar PslrLayoutRule
        start start
        lr :pslr
        tokens do
          token ID : String = /[a-z]+/
          token YYLAYOUT_WS : String = / +/
        end
        rule start : String
          | ID, YYLAYOUT_WS, ID => "bad"
        end
      end
      CRG
    ex = expect_raises(ParseError, "layout token YYLAYOUT_WS must not appear in a grammar rule") do
      lower_pslr_layout_crg(text)
    end
    ex.message.to_s.should contain("pslr_layout.crg")
  end

  it "includes layout tokens in profiles and resolves layout comment conflicts with precedence" do
    grammar = lower_pslr_layout_crg(layout_comment_crg)
    spec = grammar.lexer_spec || raise "Missing lexer spec"
    conflicts = Lrama::LexicalConflictAnalyzer.new(spec).analyze
    conflict = conflicts.find! { |entry| entry.left == "DIV" && entry.right == "YYLAYOUT_COMMENT" }
    conflict.kind.should eq(:length)
    conflict.resolution.should eq(:resolved)
    conflict.winner.should eq("YYLAYOUT_COMMENT")

    states = pslr_layout_states(grammar)
    states.validate!(Lrama::Logger.new(IO::Memory.new))
    accepts = states.scanner_accepts || raise "Missing scanner accepts"
    start_state = states.states.first
    comment = accepts.dfa_state_for("INITIAL", "/* comment */") || raise "Missing comment scanner state"
    entry = accepts.entry(start_state.id, "INITIAL", comment) || raise "Missing comment entry"
    entry.layout?.should be_true
    entry.token.should eq("YYLAYOUT_COMMENT")
  end

  it "reports unresolved layout comment scanner conflicts" do
    grammar = lower_pslr_layout_crg(layout_comment_crg(precedence: false))
    states = pslr_layout_states(grammar)
    accepts = states.scanner_accepts || raise "Missing scanner accepts"
    accepts.conflicts.should_not be_empty
    output = IO::Memory.new
    expect_raises(Lrama::States::ConflictError, "Unresolved PSLR lexical conflicts") do
      states.validate!(Lrama::Logger.new(output))
    end
    message = output.to_s
    message.should contain("unresolved PSLR scanner conflict")
    message.should contain("DIV")
    message.should contain("YYLAYOUT_COMMENT")
  end

  it "does not expand lexical ties through layout injection alone" do
    text = <<-CRG
      grammar PslrLayoutTie
        start start
        lr :pslr
        tokens do
          token X : String = /x/
          token YYLAYOUT_WS : String = / +/
          token LAYOUT_ALIAS : String = / +/
          lex_tie YYLAYOUT_WS, LAYOUT_ALIAS
        end
        rule start : String
          | X => "x"
        end
      end
      CRG
    grammar = lower_pslr_layout_crg(text)
    layout = grammar.find_symbol_by_s_value!("YYLAYOUT_WS").number || raise "Missing layout"
    alias_number = grammar.find_symbol_by_s_value!("LAYOUT_ALIAS").number || raise "Missing alias"
    states = pslr_layout_states(grammar)
    table = Lrama::TableBuilder.new(states, grammar)
    table.state_token_profiles.each do |profile|
      profile.includes?(layout).should be_true
      profile.includes?(alias_number).should be_false
    end
    accepts = states.scanner_accepts || raise "Missing scanner accepts"
    start_state = states.states.first
    space = accepts.dfa_state_for("INITIAL", " ") || raise "Missing space state"
    accepts.token(start_state.id, "INITIAL", space).should eq("YYLAYOUT_WS")
    accepts.conflicts.should be_empty
  end

  it "allows self shortest-match precedence and cyclic identity declarations for fallback rows" do
    self_text = <<-CRG
      grammar PslrSelfShortest
        start start
        lr :pslr
        tokens do
          token SELF : String = /a+/
          lex_prec SELF -s SELF
        end
        rule start : String
          | SELF => "self"
        end
      end
      CRG
    self_grammar = lower_pslr_layout_crg(self_text)
    spec = self_grammar.lexer_spec || raise "Missing lexer spec"
    spec.lexical_precedences.any? { |entry| entry.left == "SELF" && entry.right == "SELF" && entry.length_mode == :shortest }.should be_true

    cycle_text = <<-CRG
      grammar PslrCycleFallback
        start start
        lr :pslr
        tokens do
          token CYC_A : String = /~/
          token CYC_B : String = /~/
          token CYC_C : String = /~/
          lex_prec CYC_A <- CYC_B
          lex_prec CYC_B <- CYC_C
          lex_prec CYC_C <- CYC_A
        end
        rule start : String
          | CYC_A => "cycle"
        end
      end
      CRG
    cycle_grammar = lower_pslr_layout_crg(cycle_text)
    states = pslr_layout_states(cycle_grammar)
    accepts = states.scanner_accepts || raise "Missing scanner accepts"
    tilde = accepts.dfa_state_for("INITIAL", "~") || raise "Missing tilde state"
    accepts.fallback_token("INITIAL", tilde).should eq("CYC_A")
  end
end
