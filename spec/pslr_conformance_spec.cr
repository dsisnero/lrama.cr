require "./deferred/generator_correctness/support"

private def c5_grammar(tokens : String) : Lrama::Grammar
  DeferredGeneratorCorrectness.lower_crg(<<-CRG)
    grammar C5Scanner
      lr :pslr
      tokens do
    #{tokens}
      end
      rule start : String
        | A => "a"
      end
    end
    CRG
end

private def c5_scanner(tokens : String) : Lrama::LexerSpec
  c5_grammar(tokens).lexer_spec || raise "Missing test scanner"
end

describe "PSLR scanner compatibility over all prefixes" do
  it "checks repetitions to exhaustion of the finite configuration product" do
    spec = c5_scanner("token A : String = /a+/\ntoken B : String = /a+/\nlex_prec B <~ A")
    checker = Lrama::PslrScannerCompatibility.new(spec)
    checker.compatible?(["A"], ["A", "B"]).should be_true
    checker.compatible?(["A"], ["B"]).should be_false
    checker.compatible?([] of String, ["A", "B"]).should be_true
  end

  it "treats a side without a matching prefix as irrelevant" do
    spec = c5_scanner("token A : String = /a+/\ntoken B : String = /b+/")
    Lrama::PslrScannerCompatibility.new(spec).compatible?(["A"], ["B"]).should be_true
  end

  it "continues beyond a common first winner and retains every shorter token" do
    spec = c5_scanner("token A : String = /a+/\ntoken B : String = /a/\nlex_prec B <- A\nlex_prec B -s A")
    Lrama::PslrScannerCompatibility.new(spec).compatible?(["A"], ["A", "B"]).should be_false
  end

  it "allows two unresolved sides to merge" do
    spec = c5_scanner("token A : String = /a/\ntoken B : String = /a/\ntoken C : String = /a/")
    Lrama::PslrScannerCompatibility.new(spec).compatible?(["A", "B"], ["A", "C"]).should be_true
  end

  it "adds tied tokens before comparing selections" do
    spec = c5_scanner("token A : String = /a/\ntoken B : String = /b/\ntoken C : String = /b/\nlex_tie A, C\nlex_prec B <- C")
    Lrama::PslrScannerCompatibility.new(spec).compatible?(["A"], ["B"]).should be_false
  end
end

describe "PSLR finalized lexical ties" do
  it "does not tie nonconflicting pairs introduced by a set" do
    spec = c5_scanner("token A : String = /a/\ntoken M : String = /m/\ntoken W : String = /m/\nsymbol_set group = M\nlex_tie A, group\nlex_tie A, W")
    ties = Lrama::PslrLexicalTies.new(spec)
    ties.tied?("A", "M").should be_false
    ties.tied?("A", "W").should be_true
  end

  it "gives a token-pair no-tie priority over a set-pair tie" do
    spec = c5_scanner("token A : String = /a/\ntoken B : String = /a/\nsymbol_set left = A\nsymbol_set right = B\nlex_tie left, right\nlex_no_tie A, B")
    ties = Lrama::PslrLexicalTies.new(spec)
    ties.tied?("A", "B").should be_false
    ties.no_tie?("B", "A").should be_true
  end

  it "refuses a no-tie contradicted by an equally strong transitive path" do
    spec = c5_scanner("token A : String = /a/\ntoken B : String = /b/\ntoken C : String = /c/\nlex_tie A, B\nlex_tie B, C\nlex_no_tie A, C")
    expect_raises(ParseError, /transitive/) { Lrama::PslrLexicalTies.new(spec) }
  end
end

describe "PSLR contextual precedence diagnostics" do
  it "retains legacy pattern use and reports precedence unused by parser contexts separately" do
    grammar = c5_grammar("token A : String = /a/\ntoken B : String = /aa/\nlex_prec A -~ B")
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_pslr
    states.pslr_used_lex_prec_indices.should contain(0)
    (states.scanner_accepts || raise "Missing scanner accepts").used_precedence_indices.should_not contain(0)
    output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(output, states)
    output.to_s.should contain("PSLR Context-Useless %lex-prec Rules")
    output.to_s.should contain("A -~ B [line")
  end
end

describe "Unmerged native PSLR" do
  it "keeps a reduction empty when precedence removes every known lookahead" do
    grammar = DeferredGeneratorCorrectness.lower_y("%token A\n%%\ns: n A;\nn: %empty;\n")
    rule = grammar.rules.find { |entry| entry.lhs.try(&.name) == "n" } || raise "Missing epsilon rule"
    token = grammar.find_symbol_by_s_value!("A")
    state = Lrama::State.new(0, grammar.eof_symbol!, [Lrama::State::Item.new(rule, 0)])
    state.compute_transitions_and_reduces
    state.set_look_ahead(rule, [token])
    reduce = state.reduces.first
    reduce.add_not_selected_symbol(token)
    state.acceptable_reduce_lookahead(reduce).should eq([] of Lrama::Grammar::Symbol)
  end

  it "honors an explicitly empty canonical epsilon-item snapshot" do
    grammar = DeferredGeneratorCorrectness.lower_y("%token A\n%%\ns: n A;\nn: %empty;\n")
    rule = grammar.rules.find { |entry| entry.lhs.try(&.name) == "n" } || raise "Missing epsilon rule"
    item = Lrama::State::Item.new(rule, 0)
    state = Lrama::State.new(0, grammar.eof_symbol!, [item])
    state.compute_transitions_and_reduces
    state.set_look_ahead(rule, [] of Lrama::Grammar::Symbol)
    state.item_lookahead_set = {item => [] of Lrama::Grammar::Symbol}
    state.acceptable_reduce_lookahead(state.reduces.first).should eq([] of Lrama::Grammar::Symbol)
  end

  it "keeps distinct LR(1) lookaheads and refreshes public snapshots after LALR" do
    grammar = DeferredGeneratorCorrectness.lower_crg(<<-CRG)
      grammar CanonicalContexts
        lr :pslr
        tokens do
          token A : String = /a/
          token B : String = /b/
          token C : String = /c/
          token D : String = /d/
          token E : String = /e/
        end
        rule start : String
          | A, n, D => "a"
          | B, n, E => "b"
        end
        rule n : String
          | C => "c"
        end
      end
      CRG
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_canonical_pslr
    contexts = [] of Array(String)
    states.states.each do |state|
      state.reduces.each do |reduce|
        next unless reduce.rule.lhs.try(&.name) == "n"
        expected = reduce.look_ahead || raise "Missing canonical reduction lookahead"
        state.item_lookahead_set[reduce.item].should eq(expected)
        states.la[state.id][reduce.rule.id || 0].should eq(expected)
        contexts << expected.map(&.name)
      end
    end
    contexts.sort.should eq([["D"], ["E"]])
  end
end
