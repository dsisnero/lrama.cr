require "./spec_helper"
require "json"

cases = JSON.parse(File.read("spec/fixtures/diagnostics/cli.json")).as_a
observations = File.read_lines("spec/fixtures/vendor/warnings/diagnostics-cli.jsonl").map { |line| JSON.parse(line) }
["undefined-parameterized", "wrong-arity"].each do |name|
  it "reports the complete frozen-source #{name} CLI failure" do
    entry = cases.find { |row| row["name"].as_s == name } || raise "Missing source case"
    expected = observations.find { |row| row[0].as_s == name } || raise "Missing source observation"
    folder = "temp/diagnostics-cli/paired"
    Dir.mkdir_p(folder)
    input = "#{folder}/input.y"
    output = "#{folder}/parser.out"
    File.write(input, entry["source"].as_s)
    File.write(output, "existing output\n")
    stdout = IO::Memory.new
    stderr = IO::Memory.new
    status = Lrama::CLI.run(entry["args"].as_a.map(&.as_s) + ["-o", output, input], stdout, stderr)
    actual = JSON.parse([name, status, stdout.to_s, stderr.to_s, File.read(output) != "existing output\n"].to_json)
    actual.should eq(expected)
  end
end

require "./support/vendor_parameter_error_observation"

oracles = File.read_lines("spec/fixtures/vendor/parameter_errors/oracle.jsonl").map { |line| JSON.parse(line) }
JSON.parse(File.read("spec/fixtures/vendor/parameter_errors/cases.json")).as_a.each do |entry|
  it "preserves the complete source parameter error contract for #{entry["name"].as_s}" do
    expected = oracles.find { |row| row["name"] == entry["name"] } || raise "Missing source observation"
    VendorParameterErrorObservation.observe(entry).should eq(expected)
  end
end

["undefined-parameterized", "wrong-arity"].each do |name|
  it "closes the owned input and preserves existing files for #{name}" do
    entry = cases.find { |row| row["name"].as_s == name } || raise "Missing source case"
    folder = "temp/vendor-parameter-errors/owned"
    Dir.mkdir_p(folder)
    options = Lrama::Options.new
    input = IO::Memory.new(entry["source"].as_s)
    options.y = input
    options.grammar_file = "owned.y"
    options.outfile = "#{folder}/parser.out"
    options.report_file = "#{folder}/report.out"
    File.write(options.outfile, "existing output\n")
    File.write((options.report_file || raise "Missing report"), "existing report\n")
    error = expect_raises(Exception) { Lrama::Command.new(options, IO::Memory.new, IO::Memory.new).run }
    (error.message || "").should contain(name == "wrong-arity" ? "Invalid number of arguments. `custom` takes 1 argument, but 2 are given" : "Parameterized rule does not exist. `absent`")
    input.closed?.should be_true
    File.read(options.outfile).should eq("existing output\n")
    File.read((options.report_file || raise "Missing report")).should eq("existing report\n")
  end
end
