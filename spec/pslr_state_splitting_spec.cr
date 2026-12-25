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

  it "exposes reduce-lookahead tokens in PSLR split state profiles" do
    grammar = lower_pslr_crg(pslr_merge_grammar)
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_pslr
    table = Lrama::TableBuilder.new(states, grammar)

    names_by_number = {} of Int32 => String
    grammar.symbols.each do |symbol|
      if number = symbol.number
        names_by_number[number] = symbol.name
      end
    end
    core = states.states.find { |state| state.id == states.pslr_lexical_inadequacies.first.state_id } || raise "Missing split core"
    profiles = core.ielr_isocores.map do |state|
      names = table.state_token_profiles[state.id].compact_map { |number| names_by_number[number]? }
      names.sort!
      names
    end
    profiles.sort.should eq([["ANGLE"], ["RSHIFT"]])
    table.to_tables.state_token_profiles.should eq(table.state_token_profiles)
  end

  it "expands tied tokens in PSLR state profiles" do
    text = <<-CRG
      grammar PslrTies
        start document
        lr :pslr
        tokens do
          token A : String = /a/
          token B : String = /b/
          lex_tie A, B
        end
        rule document : String
          | a: A, b: B => a + b
        end
      end
      CRG
    grammar = lower_pslr_crg(text)
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_pslr
    table = Lrama::TableBuilder.new(states, grammar)
    names_by_number = {} of Int32 => String
    grammar.symbols.each do |symbol|
      if number = symbol.number
        names_by_number[number] = symbol.name
      end
    end
    profiles = table.state_token_profiles.map do |numbers|
      names = numbers.compact_map { |number| names_by_number[number]? }
      names.sort!
      names
    end
    profiles.should contain(["A", "B"])
  end

  it "removes nonassoc error tokens from PSLR state profiles" do
    text = <<-CRG
      grammar PslrNonassoc
        start start
        lr :pslr
        precedence do
          nonassoc PLUS
        end
        tokens do
          token NUM : Int32 = /[0-9]+/
          token PLUS : String = "+"
        end
        rule start : String
          | e: expr => e
        end
        rule expr : String
          | n: NUM => n.to_s
          | l: expr, PLUS, r: expr => l + r
        end
      end
      CRG
    grammar = lower_pslr_crg(text)
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_pslr
    table = Lrama::TableBuilder.new(states, grammar)
    plus = grammar.find_symbol_by_s_value!("PLUS").number || raise "Missing PLUS number"
    error_states = states.states.select { |state| state.resolved_conflicts.any? { |conflict| conflict.which == :error } }
    error_states.should_not be_empty
    error_states.each do |state|
      table.state_token_profiles[state.id].includes?(plus).should be_false
    end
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
