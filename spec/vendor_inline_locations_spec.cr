require "./spec_helper"
require "json"

private def inline_location_grammar(source : String)
  file = Lrama::Lexer::GrammarFile.new("inline_locations.y", source)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  grammar
end

describe "Logical inline locations" do
  JSON.parse(File.read(File.join(__DIR__, "fixtures", "vendor", "inline_locations_execution.json"))).as_a.each do |entry|
    it "retains logical ranges for #{entry["name"]}" do
      grammar = inline_location_grammar(entry["native"].as_s)
      grammar.locations?.should be_true
      final = grammar.rules.last.token_code.as(Lrama::Grammar::Inline::PlannedCode)
      final.program.default_location.should_not be_nil
      grammar.rules.each do |rule|
        if (code = rule.token_code).is_a?(Lrama::Grammar::Inline::PlannedCode)
          code.program.location_setup.each do |definition|
            definition.range.operands.all?(&.location?).should be_true
          end
        end
      end
    end
  end

  it "keeps user actions out of range-only dependency replay" do
    entry = JSON.parse(File.read(File.join(__DIR__, "fixtures", "vendor", "inline_locations_execution.json"))).as_a.find { |value| value["name"] == "default-location-replay" } || raise "Missing range replay consumer"
    grammar = inline_location_grammar(entry["native"].as_s)
    actions = grammar.rules.select(&.position_in_original_rule_rhs)
    actions.size.should eq(1)
    code = actions.first.token_code.as(Lrama::Grammar::Inline::PlannedCode)
    code.s_value.should_not contain("counter.ticks +=")
    code.program.location_setup.size.should eq(1)
    final = grammar.rules.last.token_code.as(Lrama::Grammar::Inline::PlannedCode)
    final.s_value.scan("counter.ticks +=").size.should eq(1)
  end

  it "does not enable locations for an unused template" do
    grammar = inline_location_grammar("%token NUM\n%rule %inline unused(X): X { @$ = @1; };\n%%\nstart: NUM;\n")
    grammar.locations?.should be_false
    grammar.rules.last.token_code.should be_nil
  end

  it "bounds growing instances encountered during location reachability" do
    instance = "NUM"
    210.times { instance = "pass(#{instance})" }
    source = "%token NUM\n%rule pass(X): X;\n%rule %inline unused(X): X { @$ = @1; };\n%%\nstart: #{instance};\n"
    expect_raises(Exception, "exceeds 200 symbols") { inline_location_grammar(source) }
  end

  JSON.parse(File.read(File.join(__DIR__, "fixtures", "vendor", "inline_shared_locations_execution.json"))).as_a.each do |entry|
    it "shares only the saved reduction for #{entry["name"]}" do
      grammar = inline_location_grammar(entry["native"].as_s)
      cached = grammar.parameterized_resolver.inline_stack_builders.values
      cached.size.should eq(1)
      saved_name = cached.first.lhs.try(&.name) || raise "Missing saved LHS"
      saved = grammar.rules.select { |rule| rule.lhs.try(&.name) == saved_name }
      saved.size.should eq(1)
      alternatives = grammar.rules.select { |rule| rule.lhs.try(&.name) == "start" }
      alternatives.size.should eq(2)
      common = alternatives.map { |rule| rule.rhs!.select(&.nterm?).map(&.name) }.reduce { |left, right| left & right }
      common.should eq([saved_name])
      saved.first.original_rule.same?(alternatives.first).should be_true
      grammar.rules.map(&.id).uniq!.size.should eq(grammar.rules.size)
    end
  end
end
