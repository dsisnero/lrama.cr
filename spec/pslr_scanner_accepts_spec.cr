require "./spec_helper"

private def build_pslr_scanner_accepts(text : String)
  file = Lrama::Lexer::GrammarFile.new("scanner_accepts.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr
  table = Lrama::TableBuilder.new(states, grammar)
  accepts = states.scanner_accepts || raise "Missing scanner accepts"
  {grammar, states, table, accepts}
end

private def pslr_one_sided_scanner_text : String
  <<-CRG
    grammar PslrScannerOneSided
      start document
      lr :pslr
      tokens do
        token OPEN : String = "<"
        token NUMBER : String = "#"
        token A : String = /a/
        token ANGLE : String = ">"
        token RSHIFT : String = ">>"
      end
      rule document : String
        | value: p1 => value
        | value: p2 => value
      end
      rule p1 : String
        | OPEN, value: x, ANGLE => value
      end
      rule p2 : String
        | NUMBER, value: x, RSHIFT => value
      end
      rule x : String
        | A => "x"
      end
    end
    CRG
end

private def pslr_witness_scanner_text : String
  <<-CRG
    grammar PslrScannerWitness
      start start
      lr :pslr
      tokens do
        token IF : String = /if/
        token IDENT : String = /[a-z]+/
        token PLUS : String = "+"
        token DASH : String = "-"
        lex_prec IDENT <~ IF
        lex_tie PLUS, DASH
      end
      rule start : String
        | w: IF => w
        | i: IDENT => i
        | p: PLUS => p
      end
    end
    CRG
end

private def pslr_layout_scanner_text : String
  <<-'CRG'
    grammar PslrScannerLayout
      start start
      lr :pslr
      tokens do
        layout /[ \t]+/
        skip /[\r\n]+/
        token A : String = "a"
      end
      rule start : String
        | a: A => a
      end
    end
    CRG
end

describe Lrama::ScannerAccepts do
  it "tabulates one-sided per-parser-state rows and fallback decisions" do
    grammar, states, table, accepts = build_pslr_scanner_accepts(pslr_one_sided_scanner_text)
    angle = grammar.find_symbol_by_s_value!("ANGLE").number || raise "Missing ANGLE"
    rshift = grammar.find_symbol_by_s_value!("RSHIFT").number || raise "Missing RSHIFT"
    angle_state = states.states.find { |state| table.state_token_profiles[state.id] == [angle] } || raise "Missing ANGLE state"
    rshift_state = states.states.find { |state| table.state_token_profiles[state.id] == [rshift] } || raise "Missing RSHIFT state"
    angle_lexeme_state = accepts.dfa_state_for("INITIAL", ">") || raise "Missing > scanner state"
    rshift_lexeme_state = accepts.dfa_state_for("INITIAL", ">>") || raise "Missing >> scanner state"

    accepts.token(angle_state.id, "INITIAL", angle_lexeme_state).should eq("ANGLE")
    accepts.token(angle_state.id, "INITIAL", rshift_lexeme_state).should be_nil
    accepts.token(rshift_state.id, "INITIAL", angle_lexeme_state).should be_nil
    accepts.token(rshift_state.id, "INITIAL", rshift_lexeme_state).should eq("RSHIFT")
    accepts.fallback_token("INITIAL", angle_lexeme_state).should eq("ANGLE")
    accepts.fallback_token("INITIAL", rshift_lexeme_state).should eq("RSHIFT")
    table.scanner_accepts.should eq(accepts)
  end

  it "resolves multiple conflict witnesses and tied-token scanner rows" do
    grammar, states, table, accepts = build_pslr_scanner_accepts(pslr_witness_scanner_text)
    if_number = grammar.find_symbol_by_s_value!("IF").number || raise "Missing IF"
    plus_number = grammar.find_symbol_by_s_value!("PLUS").number || raise "Missing PLUS"
    start_state = states.states.find do |state|
      profile = table.state_token_profiles[state.id]
      profile.includes?(if_number) && profile.includes?(plus_number)
    end || raise "Missing start state"
    if_lexeme_state = accepts.dfa_state_for("INITIAL", "if") || raise "Missing if state"
    ifa_lexeme_state = accepts.dfa_state_for("INITIAL", "ifa") || raise "Missing ifa state"
    plus_lexeme_state = accepts.dfa_state_for("INITIAL", "+") || raise "Missing + state"
    dash_lexeme_state = accepts.dfa_state_for("INITIAL", "-") || raise "Missing - state"

    accepts.token(start_state.id, "INITIAL", if_lexeme_state).should eq("IF")
    accepts.token(start_state.id, "INITIAL", ifa_lexeme_state).should eq("IDENT")
    accepts.token(start_state.id, "INITIAL", plus_lexeme_state).should eq("PLUS")
    accepts.token(start_state.id, "INITIAL", dash_lexeme_state).should eq("DASH")
    accepts.fallback_token("INITIAL", if_lexeme_state).should eq("IF")
    accepts.fallback_token("INITIAL", ifa_lexeme_state).should eq("IDENT")

    untied_text = pslr_witness_scanner_text.sub("lex_tie PLUS, DASH\n", "")
    untied_grammar, untied_states, untied_table, untied_accepts = build_pslr_scanner_accepts(untied_text)
    untied_if = untied_grammar.find_symbol_by_s_value!("IF").number || raise "Missing IF"
    untied_plus = untied_grammar.find_symbol_by_s_value!("PLUS").number || raise "Missing PLUS"
    untied_start = untied_states.states.find do |state|
      profile = untied_table.state_token_profiles[state.id]
      profile.includes?(untied_if) && profile.includes?(untied_plus)
    end || raise "Missing untied start state"
    untied_dash_state = untied_accepts.dfa_state_for("INITIAL", "-") || raise "Missing untied - state"
    untied_accepts.token(untied_start.id, "INITIAL", untied_dash_state).should be_nil
  end

  it "reports unresolved complete rows while using declaration order for fallback decisions" do
    text = <<-CRG
      grammar PslrScannerFallback
        start start
        lr :pslr
        tokens do
          token C : String = /x/
          token B : String = /x/
          token A : String = /x/
          lex_prec C <- B
          lex_prec B <- A
        end
        rule start : String
          | c: C => c
          | b: B => b
          | a: A => a
        end
      end
      CRG
    _grammar, states, _table, accepts = build_pslr_scanner_accepts(text)
    start_state = states.states.first
    x_state = accepts.dfa_state_for("INITIAL", "x") || raise "Missing x state"

    accepts.token(start_state.id, "INITIAL", x_state).should be_nil
    accepts.fallback_token("INITIAL", x_state).should eq("C")
    accepts.conflicts.should_not be_empty
  end

  it "records layout and skip rows for scanner states" do
    _grammar, states, _table, accepts = build_pslr_scanner_accepts(pslr_layout_scanner_text)
    start_state = states.states.first
    space_state = accepts.dfa_state_for("INITIAL", " ") || raise "Missing space state"
    newline_state = accepts.dfa_state_for("INITIAL", "\n") || raise "Missing newline state"

    accepts.token(start_state.id, "INITIAL", space_state).should be_nil
    accepts.entry(start_state.id, "INITIAL", space_state).try(&.layout?).should be_true
    accepts.entry(start_state.id, "INITIAL", newline_state).try(&.skip?).should be_true
    accepts.fallback_entry("INITIAL", space_state).try(&.layout?).should be_true
    accepts.fallback_entry("INITIAL", newline_state).try(&.skip?).should be_true
    accepts.layout_count.should be >= 1
    accepts.skip_count.should be >= 1
  end

  it "renders scanner/profile/split metrics through --report=pslr" do
    _grammar, states, _table, accepts = build_pslr_scanner_accepts(pslr_one_sided_scanner_text)
    output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(output, states)
    text = output.to_s
    text.should contain("PSLR Scanner Metrics")
    text.should contain("parser states: #{states.states.size}")
    text.should contain("distinct profiles: #{accepts.distinct_profile_count}")
    text.should contain("scanner FSA states: #{accepts.scanner_fsa_state_count}")
    text.should contain("accepting columns: #{accepts.column_count}")
    text.should contain("defined cells: #{accepts.defined_count}")
    text.should contain("undefined cells: #{accepts.undefined_count}")
    text.should contain("token cells: #{accepts.token_count}")
    text.should contain("layout cells: #{accepts.layout_count}")
    text.should contain("skip cells: #{accepts.skip_count}")
    text.should contain("fallback cells: #{accepts.fallback_count}")
    text.should contain("complete conflicts: #{accepts.conflicts.size}")
    text.should contain("split cores: 1")
    text.should contain("split states: 2")
  end

  it "emits scanner accept rows and state ids in generated PSLR parsers" do
    grammar, _states, table, _accepts = build_pslr_scanner_accepts(pslr_one_sided_scanner_text)
    source = String.build do |io|
      Lrama::Generator::Crystal.new(grammar, table.to_tables, "PslrScannerParser").render(io)
    end
    source.should contain("SCANNER_ACCEPTS =")
    source.should contain("FALLBACK_SCANNER_ACCEPTS =")
    source.should contain("Lrama::Runtime::TokenProfile.new(STATE_TOKEN_PROFILES[state], state)")
  end

  it "preserves optional parser state ids on runtime token profiles" do
    profile = Lrama::Runtime::TokenProfile.new([2, 1], 4)
    profile.state_id.should eq(4)
    profile.symbols.should eq([1, 2])
    Lrama::Runtime::TokenProfile.new([1]).state_id.should be_nil
  end
end
