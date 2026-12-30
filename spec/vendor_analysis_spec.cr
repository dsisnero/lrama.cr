require "./spec_helper"
require "./support/analysis_reports"
require "json"

private def vendor_analysis_states(source : String)
  AnalysisReports.build(source, "ielr")[1]
end

private def vendor_analysis_report(source : String)
  output = IO::Memory.new
  Lrama::Reporter::Ielr.new(ielr: true).report(output, vendor_analysis_states(source))
  output.to_s
end

vendor_report_cases = JSON.parse(File.read("spec/fixtures/vendor/analysis/report_cases.json")).as_a

describe "Latest-vendor IELR state visibility" do
  it "omits a split reached only through a disabled shift while honoring explicit retention" do
    source = vendor_report_cases[0]["source"].as_s
    vendor_analysis_report(source).should be_empty
    vendor_analysis_report("%define lr.keep-unreachable-state true\n" + source).should contain("IELR Isocores")
  end

  it "reports surviving splits even when their original core is omitted" do
    report = vendor_analysis_report(vendor_report_cases[1]["source"].as_s)
    ["omitted LALR state", "IELR states 24, 25", "Lookahead differences", "Why it split"].each { |text| report.should contain(text) }
    report.should_not contain("state 27")
  end
end

require "./support/vendor_analysis"

{
  "redirect_order"  => %w[t0 t1 t1 t1 t0],
  "recursive_merge" => %w[t0 t0 t2 t1 t3 t1 t2],
}.each do |name, sentence|
  it "accepts the canonical-LR sentence after recursive merging in #{name}" do
    source = File.read("spec/fixtures/vendor/analysis/#{name}.y")
    grammar, states = AnalysisReports.build(source, "ielr")
    VendorAnalysis.accepts?(grammar, states, sentence).should be_true
  end
end

it "retains creation snapshots and identity membership while exposing contiguous parser IDs" do
  states = vendor_analysis_states(vendor_report_cases[1]["source"].as_s)
  states.states.size.should eq(26)
  states.states.map(&.id).should eq((0...26).to_a)
  original = states.states_in_creation_order
  original.size.should eq(34)
  omitted = original.reject { |state| states.includes?(state) }
  omitted.size.should eq(8)
  omitted.all? { |state| state.id >= states.states.size }.should be_true
  states.states.each do |state|
    states.includes?(state).should be_true
    ghost = Lrama::State.new(state.id, state.accessing_symbol, state.kernels)
    states.includes?(ghost).should be_false
    state.selected_transitions.all? { |transition| states.includes?(transition.to_state) }.should be_true
  end
  original.same?(states.states_in_creation_order).should be_true
end

it "restores the original graph before IELR when LALR already omitted states" do
  source = vendor_report_cases[1]["source"].as_s
  file = Lrama::Lexer::GrammarFile.new("analysis.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.states_in_creation_order.size.should be > states.states.size
  states.compute_ielr
  states.states.size.should eq(26)
  output = IO::Memory.new
  Lrama::Reporter::Ielr.new(ielr: true).report(output, states)
  output.to_s.should eq(vendor_analysis_report(source))
end

it "keeps disabled shifts out of the selected transition view without changing the full view" do
  states = vendor_analysis_states("%define lr.keep-unreachable-state true\n" + vendor_report_cases[0]["source"].as_s)
  disabled = states.states.flat_map(&.term_transitions).select(&.not_selected)
  disabled.should_not be_empty
  disabled.each do |shift|
    shift.from_state.transitions.any?(&.same?(shift)).should be_true
    shift.from_state.selected_transitions.any?(&.same?(shift)).should be_false
  end
end

["", "true", "false", "invalid"].each do |value|
  it "interprets the keep-unreachable Boolean #{value.inspect}" do
    file = Lrama::Lexer::GrammarFile.new("boolean.y", "%%\nstart: 'a';\n")
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
    grammar.keep_unreachable_state?.should be_false
    grammar.define["lr.keep-unreachable-state"] = value
    if value == "invalid"
      expect_raises(Exception, "invalid value for %define Boolean variable 'lr.keep-unreachable-state'") { grammar.keep_unreachable_state? }
    else
      grammar.keep_unreachable_state?.should eq(value != "false")
    end
  end
end

it "prunes nonassociative disabled shifts while keeping explicit syntax errors" do
  source = "%%\nstart: expression;\nexpression: 'a' | expression '=' expression;\n"
  grammar, states = AnalysisReports.build("%nonassoc '='\n" + source, "ielr")
  VendorAnalysis.accepts?(grammar, states, %w['a' '=' 'a']).should be_true
  VendorAnalysis.accepts?(grammar, states, %w['a' '=' 'a' '=' 'a']).should be_false
  states.states.each do |state|
    state.selected_transitions.all? { |transition| states.includes?(transition.to_state) }.should be_true
  end
end

it "reuses the reporter across retained, omitted-core and empty split groups" do
  reporter = Lrama::Reporter::Ielr.new(ielr: true)
  [vendor_report_cases[1]["source"].as_s,
   "%define lr.keep-unreachable-state true\n" + vendor_report_cases[0]["source"].as_s,
   vendor_report_cases[0]["source"].as_s].each do |source|
    output = IO::Memory.new
    reporter.report(output, vendor_analysis_states(source))
    output.to_s.should eq(vendor_analysis_report(source))
  end
end

it "validates the keep-unreachable Boolean before state construction" do
  source = "%define lr.keep-unreachable-state invalid\n%%\nstart: 'a';\n"
  file = Lrama::Lexer::GrammarFile.new("boolean.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  expect_raises(Exception, "invalid value for %define Boolean variable 'lr.keep-unreachable-state'") { grammar.validate! }
end
