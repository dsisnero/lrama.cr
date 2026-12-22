require "./spec_helper"

private def cli_report_grammar(text : String)
  grammar_file = Lrama::Lexer::GrammarFile.new("cli_report.y", text)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(grammar_file)).parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new)
  states.compute
  states.compute_ielr if grammar.ielr_defined?
  {grammar, states}
end

describe Lrama::Logger do
  it "writes exact helper output and returns the caller-owned stream" do
    output = IO::Memory.new
    logger = Lrama::Logger.new(output)
    logger.line_break.same?(output).should be_true
    logger.trace("hello").same?(output).should be_true
    logger.warn("careful").same?(output).should be_true
    logger.error("bad").same?(output).should be_true
    output.to_s.should eq("\nhello\nwarning: careful\nerror: bad\n")
  end
end

describe Lrama::Reporter do
  it "supports keyword options while retaining the Hash adapter and report return value" do
    _, states = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    returned = Lrama::Reporter.new(grammar: true).report(output, states)
    returned.should eq(states.states)
    output.to_s.should contain("Grammar\n")

    output = IO::Memory.new
    returned = Lrama::Reporter.new({:rules => true}).report(output, states)
    returned.should eq(states.states)
    output.to_s.should contain("Rule Usage Frequency")
  end
end

describe Lrama::Reporter::States do
  it "returns the reported state collection" do
    _, states = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    Lrama::Reporter::States.new(itemsets: true).report(output, states).should eq(states.states)
  end
end

describe Lrama::Tracer do
  it "supports keyword options and routes trace flags like source" do
    grammar, states = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    tracer = Lrama::Tracer.new(output, rules: true, actions: true, automaton: true)
    tracer.trace(grammar)
    tracer.trace_closure(states.states.first)
    tracer.trace_state(states.states.first)
    tracer.trace_state_list_append(0, states.states.first)
    output.to_s.should eq(<<-OUTPUT + "\n")
      Grammar rules:
      $accept -> start YYEOF
      start -> A
      Grammar rules with actions:
      $accept -> start YYEOF {}
      start -> A {}
      Closure: input
        . start "end of file"  (rule 0)


      Closure: output
        . start "end of file"  (rule 0)
        . A  (rule 1)


      Processing state 0 (reached by "end of file")
      state_list_append (state = 0, symbol = 0 ("end of file"))
      OUTPUT
  end

  it "keeps the working only_explicit_rules alias and source only_explicit key" do
    grammar, _ = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    Lrama::Tracer.new(output, rules: true, only_explicit: true).trace(grammar)
    output.to_s.should eq("Grammar rules:\n$accept -> start YYEOF\nstart -> A\n")

    output = IO::Memory.new
    Lrama::Tracer.new(output, rules: true, only_explicit_rules: true).trace(grammar)
    output.to_s.should eq("Grammar rules:\n$accept -> start YYEOF\nstart -> A\n")
  end

  it "does not enable duration for disabled time options" do
    Lrama::Tracer::Duration.enabled?.should be_false
    Lrama::Tracer.new(IO::Memory.new, time: false).enable_duration
    Lrama::Tracer::Duration.enabled?.should be_false
  end
end

describe Lrama::Tracer::Actions do
  it "honors actions and ignores unknown keyword options" do
    grammar, _ = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    Lrama::Tracer::Actions.new(output, actions: true, ignored: true).trace(grammar)
    output.to_s.should eq("Grammar rules with actions:\n$accept -> start YYEOF {}\nstart -> A {}\n")

    output = IO::Memory.new
    Lrama::Tracer::Actions.new(output, actions: false).trace(grammar)
    output.to_s.should be_empty
  end
end

describe Lrama::Tracer::Rules do
  it "honors rules and only_explicit options" do
    grammar, _ = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    Lrama::Tracer::Rules.new(output, rules: true, only_explicit: false).trace(grammar)
    output.to_s.should eq("Grammar rules:\n$accept -> start YYEOF\nstart -> A\n")

    output = IO::Memory.new
    Lrama::Tracer::Rules.new(output, rules: true, only_explicit: true).trace(grammar)
    output.to_s.should be_empty
  end
end

describe Lrama::Tracer::OnlyExplicitRules do
  it "honors only_explicit and ignores the CLI-only alias" do
    grammar, _ = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    Lrama::Tracer::OnlyExplicitRules.new(output, only_explicit: true).trace(grammar)
    output.to_s.should eq("Grammar rules:\n$accept -> start YYEOF\nstart -> A\n")

    output = IO::Memory.new
    Lrama::Tracer::OnlyExplicitRules.new(output, only_explicit_rules: true).trace(grammar)
    output.to_s.should be_empty
  end
end

describe Lrama::Tracer::Closure do
  it "prints closures for automaton or closure options" do
    _, states = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    Lrama::Tracer::Closure.new(output, automaton: true).trace(states.states.first)
    output.to_s.should eq("Closure: input\n  . start \"end of file\"  (rule 0)\n\n\nClosure: output\n  . start \"end of file\"  (rule 0)\n  . A  (rule 1)\n\n\n")

    output = IO::Memory.new
    Lrama::Tracer::Closure.new(output, closure: false).trace(states.states.first)
    output.to_s.should be_empty
  end
end

describe Lrama::Tracer::State do
  it "prints state trace and state_list_append records" do
    _, states = cli_report_grammar("%token A\n%%\nstart: A;\n")
    output = IO::Memory.new
    tracer = Lrama::Tracer::State.new(output, closure: true)
    tracer.trace(states.states.first)
    tracer.trace_list_append(3, states.states.first)
    output.to_s.should eq("Processing state 0 (reached by \"end of file\")\nstate_list_append (state = 3, symbol = 0 (\"end of file\"))\n")
  end
end
