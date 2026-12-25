require "./spec_helper"

private def pslr_report_states(text : String) : Lrama::States
  file = Lrama::Lexer::GrammarFile.new("pslr_report.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_pslr
  states
end

private def pslr_split_text : String
  <<-CRG
    grammar PslrReportSplit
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

private def pslr_inherent_text(declaration : String = "") : String
  <<-CRG
    grammar PslrReportInherent
      start document
      lr :pslr
      tokens do
        token ANGLE : String = ">"
        token RSHIFT : String = ">>"
        #{declaration}
      end
      rule document : String
        | a: ANGLE => a
        | r: RSHIFT => r
      end
    end
    CRG
end

describe Lrama::Reporter::Pslr do
  it "renders lexical inadequacies with witness, resolution and split states" do
    states = pslr_report_states(pslr_split_text)
    inadequacy = states.pslr_lexical_inadequacies.first
    output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(output, states)
    text = output.to_s
    text.should start_with("PSLR Lexical Inadequacies\n\n")
    text.should contain("State #{inadequacy.state_id}: length conflict ANGLE / RSHIFT, witness \">>\", resolution unresolved, split states [")
    text.should contain(inadequacy.split_state_ids.join(", "))

    disabled = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: false).report(disabled, states)
    disabled.to_s.should eq("")
  end

  it "is gated by PSLR grammar selection and wired through the aggregate reporter" do
    states = pslr_report_states(pslr_split_text)
    output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(output, states)
    aggregate = IO::Memory.new
    Lrama::Reporter.new({:pslr => true}).report(aggregate, states)
    aggregate.to_s.should contain(output.to_s)

    non_pslr = Lrama::Lexer::GrammarFile.new("lalr.y", "%%\nstart: 'a';\n")
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(non_pslr)).parse
    grammar.prepare
    grammar.validate!
    lalr_states = Lrama::States.new(grammar)
    lalr_states.compute
    gated = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(gated, lalr_states)
    gated.to_s.should eq("")
  end

  it "includes scanner profiles and tie/no-tie resolutions in diagnostics" do
    tied_states = pslr_report_states(pslr_inherent_text("lex_tie ANGLE, RSHIFT"))
    tied = tied_states.pslr_lexical_inadequacies.first
    tied.conflict.resolution.should eq(:tied)
    tied.profile_tokens.should eq(["ANGLE", "RSHIFT"])
    tied_output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(tied_output, tied_states)
    tied_output.to_s.should contain("resolution tied")
    tied_output.to_s.should contain("profile [ANGLE, RSHIFT]")

    no_tie_states = pslr_report_states(pslr_inherent_text("lex_no_tie ANGLE, RSHIFT"))
    no_tie = no_tie_states.pslr_lexical_inadequacies.first
    no_tie.conflict.resolution.should eq(:no_tie)
    no_tie.profile_tokens.should eq(["ANGLE", "RSHIFT"])
    no_tie_output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(no_tie_output, no_tie_states)
    no_tie_output.to_s.should contain("resolution no_tie")
    no_tie_output.to_s.should contain("profile [ANGLE, RSHIFT]")
  end
end

describe Lrama::OptionParser do
  it "parses --report=pslr without changing --report=all selection" do
    pslr = Lrama::OptionParser.parse(["--report=pslr", "spec/fixtures/analysis_reports/split.y"])
    pslr.report_opts.should eq({:grammar => true, :pslr => true})
    pslr.y.close

    all = Lrama::OptionParser.parse(["--report=all", "spec/fixtures/analysis_reports/split.y"])
    all.report_opts.try(&.has_key?(:pslr)).should be_false
    all.y.close

    explicit = Lrama::OptionParser.parse(["--report=none,pslr", "spec/fixtures/analysis_reports/split.y"])
    explicit.report_opts.should eq({:pslr => true})
    explicit.y.close
  end
end

private def pslr_tie_candidate_text(declaration : String = "") : String
  <<-CRG
    grammar PslrTieCandidates
      start start
      lr :pslr
      tokens do
        token P : String = "P"
        token Q : String = "Q"
        token MARK : String = /#/
        token IF : String = /if/
        token ID : String = /[a-z]+/
        lex_prec ID <~ IF
        #{declaration}
      end
      rule start : String
        | P, MARK, IF => "if"
        | Q, MARK, ID => "id"
      end
    end
    CRG
end

describe "PSLR lexical tie candidate diagnostics" do
  it "reports one-sided scanner-conflicting tokens and suppressses them" do
    states = pslr_report_states(pslr_tie_candidate_text)
    states.lexical_tie_candidates.should eq([{"ID", "IF"}])
    output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(output, states)
    output.to_s.should contain("Lexical Tie Candidates")
    output.to_s.should contain("ID, IF")

    no_tie_states = pslr_report_states(pslr_tie_candidate_text("lex_no_tie ID, IF"))
    no_tie_states.lexical_tie_candidates.should be_empty
    no_tie_output = IO::Memory.new
    Lrama::Reporter::Pslr.new(pslr: true).report(no_tie_output, no_tie_states)
    no_tie_output.to_s.should_not contain("Lexical Tie Candidates")

    yyall_states = pslr_report_states(pslr_tie_candidate_text("lex_no_tie yyall, yyall"))
    yyall_states.lexical_tie_candidates.should be_empty

    tied_states = pslr_report_states(pslr_tie_candidate_text("lex_tie ID, IF"))
    tied_states.lexical_tie_candidates.should be_empty
  end
end

describe "PSLR lexical inadequacy validation" do
  it "accepts split lexical inadequacies without logging errors" do
    states = pslr_report_states(pslr_split_text)
    output = IO::Memory.new
    states.validate!(Lrama::Logger.new(output))
    output.to_s.should eq("")
  end

  it "logs unresolved inherent conflicts and raises a conflict error" do
    states = pslr_report_states(pslr_inherent_text)
    output = IO::Memory.new
    expect_raises(Lrama::States::ConflictError, "Unresolved PSLR lexical conflicts") do
      states.validate!(Lrama::Logger.new(output))
    end
    message = output.to_s
    message.should contain("error: unresolved PSLR lexical conflict")
    message.should contain("State 0: length conflict ANGLE / RSHIFT")
    message.should contain("witness \">>\"")
    message.should contain("split states [0]")
    message.should contain("profile [ANGLE, RSHIFT]")
  end
end
