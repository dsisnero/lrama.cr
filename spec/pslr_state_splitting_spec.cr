require "./spec_helper"

private def lower_pslr_crg(text : String) : Lrama::Grammar
  file = Lrama::Lexer::GrammarFile.new("pslr.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  grammar
end

private def pslr_merge_grammar : String
  <<-CRG
    grammar PslrMerge
      start document
      lr :pslr
      tokens do
        skip /[ \t]+/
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

describe "PSLR lexical inadequacy splitting" do
  it "accepts lr :pslr and reports the lexical conflict witness" do
    grammar = lower_pslr_crg(pslr_merge_grammar)
    grammar.pslr_defined?.should be_true
    grammar.ielr_defined?.should be_false
    states = Lrama::States.new(grammar)
    states.compute
    before_count = states.states_count

    states.compute_pslr
    states.states_count.should be > before_count

    inadequacies = states.pslr_lexical_inadequacies
    inadequacies.size.should eq(1)
    inadequacy = inadequacies.first
    inadequacy.kind.should eq(:length)
    inadequacy.left.should eq("ANGLE")
    inadequacy.right.should eq("RSHIFT")
    inadequacy.witness.should eq(">>")
    inadequacy.resolution.should eq(:unresolved)
    inadequacy.resolved_by_split?.should be_true
    inadequacy.split_state_ids.size.should be >= 2
  end

  it "splits merged reduce lookaheads into separate lexer-compatible states" do
    grammar = lower_pslr_crg(pslr_merge_grammar)
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_pslr

    core = states.states.find { |state| state.id == states.pslr_lexical_inadequacies.first.state_id } || raise "Missing split state core"
    isocores = core.ielr_isocores.sort_by(&.id)
    isocores.size.should be >= 2

    lookaheads = isocores.map do |state|
      reduce = state.reduces.find { |entry| entry.rule.lhs.try(&.name) == "x" } || raise "Missing x reduction"
      names = state.item_lookahead_set[reduce.item].map(&.name)
      names.sort!
      names
    end
    lookaheads.sort.should eq([["ANGLE"], ["RSHIFT"]])
  end

  it "reports inherent lexical conflicts that state splitting cannot separate" do
    text = <<-CRG
      grammar PslrInherent
        start document
        lr :pslr
        tokens do
          token ANGLE : String = ">"
          token RSHIFT : String = ">>"
        end
        rule document : String
          | a: ANGLE => a
          | r: RSHIFT => r
        end
      end
      CRG
    grammar = lower_pslr_crg(text)
    states = Lrama::States.new(grammar)
    states.compute
    before_count = states.states_count
    states.compute_pslr

    states.states_count.should eq(before_count)
    inadequacies = states.pslr_lexical_inadequacies
    inadequacies.size.should eq(1)
    inadequacy = inadequacies.first
    inadequacy.left.should eq("ANGLE")
    inadequacy.right.should eq("RSHIFT")
    inadequacy.witness.should eq(">>")
    inadequacy.resolution.should eq(:unresolved)
    inadequacy.resolved_by_split?.should be_false
    inadequacy.split_state_ids.should eq([0])
  end
end
