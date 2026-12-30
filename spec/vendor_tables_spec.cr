require "./spec_helper"
require "./support/analysis_reports"

private def vendor_metadata_table
  grammar, states = AnalysisReports.build(File.read("spec/fixtures/vendor/tables/metadata.y"), "lalr")
  Lrama::TableBuilder.new(states, grammar)
end

{% for name in %w[yyrbase yyrgoto yydlen yydbase yydgoto yyunit] %}
  it "exposes the frozen source {{ name.id }} metadata" do
    table = vendor_metadata_table
    table.responds_to?(:{{ name.id }}).should be_true
    if table.responds_to?(:{{ name.id }})
      expected = JSON.parse(File.read("spec/fixtures/vendor/tables/metadata_expected.json"))[{{ name }}].as_a.map(&.as_i)
      table.{{ name.id }}.should eq(expected)
      table.{{ name.id }}.same?(table.{{ name.id }}).should eq({{ name != "yyunit" }})
    end
  end
{% end %}

it "keeps rule and default-state metadata indexed by source action numbers" do
  table = vendor_metadata_table
  table.yyr1.each_with_index do |lhs, rule|
    next if rule == 0
    sequence = lhs - table.yyntokens
    table.yyrbase[rule].should eq(table.yypgoto[sequence])
    table.yyrgoto[rule].should eq(table.yydefgoto[sequence])
  end
  table.yydefact.each_with_index do |rule, state|
    table.yydlen[state].should eq(table.yyr2[rule])
    table.yydbase[state].should eq(table.yyrbase[rule])
    table.yydgoto[state].should eq(table.yyrgoto[rule])
    if rule == 0
      {table.yydlen[state], table.yydbase[state], table.yydgoto[state]}.should eq({0, 0, 0})
    end
  end
end

it "excludes explicit empty actions from the unit classification" do
  grammar, states = AnalysisReports.build("%%\nstart: 'a' {};\n", "lalr")
  table = Lrama::TableBuilder.new(states, grammar)
  table.yyunit.should eq([0, 0, 0])
end

it "allocates independent metadata caches per table builder" do
  first = vendor_metadata_table
  second = vendor_metadata_table
  first.yyrbase.should eq(second.yyrbase)
  first.yyrbase.same?(second.yyrbase).should be_false
  first.yydlen.same?(second.yydlen).should be_false
end
