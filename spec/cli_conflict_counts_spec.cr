require "./spec_helper"
require "./support/conflict_counts"

private def conflict_cli(text : String, warnings = false)
  directory = "temp/conflict-counts-cli/#{Process.pid}-#{Random.rand(1_000_000)}"
  Dir.mkdir_p(directory)
  input = "#{directory}/input.y"
  output = "#{directory}/parser.cr"
  report = "#{directory}/parser.output"
  File.write(input, text)
  File.write(output, "existing output\n")
  arguments = ["-o", output, "--report-file=#{report}"]
  arguments << "-W" if warnings
  arguments << input
  errors = IO::Memory.new
  status = Lrama::CLI.run(arguments, IO::Memory.new, errors)
  {status, errors.to_s, File.read(output), File.read(report)}
end

describe "CLI expected-conflict validation" do
  it "reports both mismatches and leaves generated output intact on failure" do
    status, errors, output, report = conflict_cli("%expect 0\n%%\nstart: 'a' 'b' | first 'b' | second 'b' | third 'b';\nfirst: 'a';\nsecond: 'a';\nthird: 'a';\n")
    status.should eq(1)
    errors.should eq("error: shift/reduce conflicts: 1 found, 0 expected\nerror: reduce/reduce conflicts: 2 found, 0 expected\n")
    output.should eq("existing output\n")
    report.should contain("1 shift/reduce, 2 reduce/reduce")
  end

  it "generates output for a matching shift/reduce expectation" do
    status, errors, output, _ = conflict_cli("%expect 1\n%%\nstart: start start | 'a';\n")
    status.should eq(0)
    errors.should eq("")
    output.should_not eq("existing output\n")
  end

  it "uses final IELR counts before validating %expect" do
    status, errors, output, report = conflict_cli("%define lr.type ielr\n%expect 0\n%%\nstart: 'a' first 'd' | 'b' first 'e' | 'a' second 'e' | 'b' second 'd';\nfirst: 'c';\nsecond: 'c';\n")
    status.should eq(0)
    errors.should eq("")
    output.should_not eq("existing output\n")
    report.should_not contain("conflicts:")
  end

  it "routes token-based conflict warnings to the supplied error stream without %expect" do
    status, errors, output, _ = conflict_cli("%%\nstart: first 'b' | first 'c' | second 'b' | second 'c';\nfirst: 'a';\nsecond: 'a';\n", warnings: true)
    status.should eq(0)
    errors.should eq("warning: reduce/reduce conflicts: 2 found\nnote: rerun with option '-Wcounterexamples' to generate conflict counterexamples\n")
    output.should_not eq("existing output\n")
  end
end
