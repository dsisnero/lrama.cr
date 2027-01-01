require "./spec_helper"
require "json"

it "reports the exact current-source injected inline cycle at its definition" do
  entry = JSON.parse(File.read("spec/fixtures/parameterized_registry/cases.json")).as_a.find { |row| row["name"].as_s == "injected-cycle" } || raise "Missing cycle fixture"
  expected = File.read_lines("spec/fixtures/vendor/parameter_errors/registry-current.jsonl").map { |line| JSON.parse(line) }.find { |row| row[0].as_s == "injected-cycle" } || raise "Missing source observation"
  parse = ->(text : String) { Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("parameter.y", text))).parse }
  grammar = parse.call(entry["target"].as_s)
  grammar.parameterized_resolver.rules = parse.call(entry["donor"].as_s).parameterized_rules
  error = expect_raises(Exception) { grammar.prepare }
  error.message.should eq(expected[1][1].as_s)
end

require "./support/vendor_inline_recursion_observation"

oracles = File.read_lines("spec/fixtures/vendor/recursion/oracle.jsonl").map { |line| JSON.parse(line) }
JSON.parse(File.read("spec/fixtures/vendor/recursion/cases.json")).as_a.each do |entry|
  it "preserves complete source recursion behavior for #{entry["name"].as_s}" do
    expected = oracles.find { |row| row["name"] == entry["name"] } || raise "Missing source observation"
    VendorInlineRecursionObservation.observe(entry).should eq(expected)
  end
end

["direct/prepare", "inline start/prepare"].each do |name|
  it "closes owned input and preserves output/report files for #{name}" do
    entry = JSON.parse(File.read("spec/fixtures/vendor/recursion/cases.json")).as_a.find { |row| row["name"].as_s == name } || raise "Missing case"
    expected = oracles.find { |row| row["name"].as_s == name } || raise "Missing source observation"
    folder = "temp/vendor-inline-recursion/owned"
    Dir.mkdir_p(folder)
    input = IO::Memory.new(entry["text"].as_s)
    options = Lrama::Options.new
    options.y = input
    options.grammar_file = "recursion.y"
    options.outfile = "#{folder}/parser.out"
    report = "#{folder}/report.out"
    options.report_file = report
    File.write(options.outfile, "existing output\n")
    File.write(report, "existing report\n")
    error = expect_raises(Exception) { Lrama::Command.new(options, IO::Memory.new, IO::Memory.new).run }
    error.message.should eq(expected["value"][2].as_s)
    input.closed?.should be_true
    File.read(options.outfile).should eq("existing output\n")
    File.read(report).should eq("existing report\n")
  end
end
