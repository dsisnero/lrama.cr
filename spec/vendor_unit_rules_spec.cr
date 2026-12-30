require "./spec_helper"
require "./support/analysis_reports"

private def vendor_unit_grammar(value : String?)
  source = File.read("spec/fixtures/vendor/tables/metadata.y")
  source = source.sub("%%", "%define lr.eliminate-unit-rules #{value}\n%%") if value
  AnalysisReports.build(source, "lalr")
end

private def vendor_unit_destinations(table)
  (table.yytable.select(&.positive?) + table.yydefgoto).uniq.sort!
end

[nil, "", "true", "false", "invalid"].each do |value|
  it "applies source unit-rule policy #{value.inspect}" do
    grammar, states = vendor_unit_grammar(value)
    if value == "invalid"
      expect_raises(Exception, "invalid value for %define Boolean variable 'lr.eliminate-unit-rules'") { Lrama::TableBuilder.new(states, grammar) }
    else
      table = Lrama::TableBuilder.new(states, grammar)
      entering_unit_states = vendor_unit_destinations(table) & [1, 6]
      entering_unit_states.should eq(value.in?({"", "true"}) ? [] of Int32 : [1, 6])
      table.yyunit.should eq([0, 0, 1, 1, 0, 1, 0, 1, 0])
    end
  end
end

it "honors the explicit preservation override without changing the state graph" do
  grammar, states = vendor_unit_grammar("true")
  before = states.states.map { |state| {state.id, state.transitions.map(&.to_state.id)} }
  optimized = Lrama::TableBuilder.new(states, grammar)
  preserved = Lrama::TableBuilder.new(states, grammar, preserve_unit_rules: true)
  (vendor_unit_destinations(optimized) & [1, 6]).should be_empty
  (vendor_unit_destinations(preserved) & [1, 6]).should eq([1, 6])
  states.states.map { |state| {state.id, state.transitions.map(&.to_state.id)} }.should eq(before)
end

it "exports preserved native runtime tables even when low-level tables eliminate units" do
  grammar, states = vendor_unit_grammar("true")
  optimized = Lrama::TableBuilder.new(states, grammar)
  preserved = Lrama::TableBuilder.new(states, grammar, preserve_unit_rules: true)
  exported = optimized.to_tables
  {exported.yypact, exported.yypgoto, exported.yydefact, exported.yydefgoto, exported.yytable, exported.yycheck}.should eq(
    {preserved.yypact, preserved.yypgoto, preserved.yydefact, preserved.yydefgoto, preserved.yytable, preserved.yycheck})
  (vendor_unit_destinations(exported) & [1, 6]).should eq([1, 6])
end

it "still rejects an invalid flag with preservation requested" do
  grammar, states = vendor_unit_grammar("invalid")
  expect_raises(Exception, "invalid value for %define Boolean variable 'lr.eliminate-unit-rules'") do
    Lrama::TableBuilder.new(states, grammar, preserve_unit_rules: true)
  end
end

it "accepts a valueless keep-unreachable flag using the same source Boolean semantics" do
  grammar, states = AnalysisReports.build("%define lr.keep-unreachable-state\n%%\nstart: 'a';\n", "lalr")
  grammar.keep_unreachable_state?.should be_true
  states.states.should_not be_empty
end
