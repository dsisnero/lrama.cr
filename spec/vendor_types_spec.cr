require "./spec_helper"
require "json"

private def current_types_parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("types.y", text))).parse
end

initial = JSON.parse(File.read("spec/fixtures/vendor/types/initial.json"))
it "rejects a repeated tagged type at both actual source declaration sites" do
  error = expect_raises(::ParseError) { current_types_parse(initial["duplicate"].as_s) }
  error.message.should eq(initial["error"].as_s)
end

it "retains the first tagged type across an untyped declaration" do
  grammar = current_types_parse(initial["untyped"].as_s)
  grammar.prepare
  grammar.types.map { |type| type.tag.try(&.s_value) }.should eq(initial["tags"].as_a.map(&.as_s))
  grammar.find_symbol_by_s_value!("start").tag.try(&.s_value).should eq("<first>")
end

require "./support/vendor_types_observation"

oracles = File.read_lines("spec/fixtures/vendor/types/oracle.jsonl").map { |line| JSON.parse(line) }
JSON.parse(File.read("spec/fixtures/vendor/types/cases.json")).as_a.each do |entry|
  it "preserves the complete source type registry observation for #{entry["name"].as_s}" do
    expected = oracles.find { |row| row["name"] == entry["name"] } || raise "Missing source observation"
    VendorTypesObservation.observe(entry).should eq(expected)
  end
end

["type-type-second", "terminal-18"].each do |name|
  it "closes owned input and preserves output/report files for type failure #{name}" do
    entry = JSON.parse(File.read("spec/fixtures/vendor/types/cases.json")).as_a.find { |row| row["name"].as_s == name } || raise "Missing case"
    expected = oracles.find { |row| row["name"].as_s == name } || raise "Missing source observation"
    folder = "temp/vendor-types/owned"
    Dir.mkdir_p(folder)
    input = IO::Memory.new(entry["text"].as_s)
    options = Lrama::Options.new
    options.y = input
    options.grammar_file = "types.y"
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
