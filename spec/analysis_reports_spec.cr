require "./spec_helper"

private def analysis_states(source : String, ielr : Bool = true)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("analysis.y", source))).parse
  grammar.define["lr.type"] = ielr ? "ielr" : "lalr"
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_ielr if ielr
  states
end

it "renders complete source IELR isocore diagnostics through the aggregate reporter" do
  states = analysis_states(File.read("spec/fixtures/analysis_reports/split.y"))
  output = IO::Memory.new
  Lrama::Reporter.new({:ielr => true}).report(output, states)
  output.to_s.should contain(File.read("spec/fixtures/analysis_reports/split.expected"))
end

it "preserves sequential repeated report selection and resets at none" do
  options = Lrama::OptionParser.parse(["--report=all", "--report=none,ielr", "spec/fixtures/analysis_reports/split.y"])
  options.report_opts.should eq({:ielr => true})
  options.y.close
end

it "does not create a default report path when report selection ends at none" do
  options = Lrama::OptionParser.parse(["--report=none", "spec/fixtures/analysis_reports/split.y"])
  options.report_file.should be_nil
  options.y.close
end

require "./support/analysis_reports"

private class InspectableIelrReporter < Lrama::Reporter::Ielr
  def released?
    @incoming_transitions.nil?
  end
end

private class FailingAnalysisIO < IO
  def read(slice : Bytes) : Int32
    raise IO::Error.new("report failure")
  end

  def write(slice : Bytes) : Nil
    raise IO::Error.new("report failure")
  end
end

it "releases IELR incoming-transition ownership after an IO exception and can be reused" do
  states = analysis_states(File.read("spec/fixtures/analysis_reports/split.y"))
  reporter = InspectableIelrReporter.new(ielr: true)
  expect_raises(IO::Error, "report failure") { reporter.report(FailingAnalysisIO.new, states) }
  reporter.released?.should be_true
  output = IO::Memory.new
  reporter.report(output, states)
  output.to_s.should eq(File.read("spec/fixtures/analysis_reports/split.expected"))
  reporter.released?.should be_true
end

[false, true].each do |enabled|
  it "gates IELR details with enabled=#{enabled} and the grammar algorithm" do
    reporter = Lrama::Reporter::Ielr.new(ielr: enabled)
    [false, true].each do |ielr|
      output = IO::Memory.new
      reporter.report(output, analysis_states(File.read("spec/fixtures/analysis_reports/split.y"), ielr))
      output.to_s.should eq(enabled && ielr ? File.read("spec/fixtures/analysis_reports/split.expected") : "")
    end
  end
end

JSON.parse(File.read("spec/fixtures/analysis_reports/cases.json")).as_a.each do |entry|
  ["lalr", "ielr"].each do |mode|
    it "keeps report text and action tables stable for #{entry["name"].as_s} in #{mode}" do
      grammar, states = AnalysisReports.build(entry["source"].as_s, mode)
      before = AnalysisReports.tables(grammar, states)
      options = {:grammar => true, :ielr => true, :rules => true, :terms => true, :itemsets => true, :lookaheads => true, :solved => true, :verbose => true}
      reporter = Lrama::Reporter.new(options)
      first = IO::Memory.new
      second = IO::Memory.new
      reporter.report(first, states)
      reporter.report(second, states)
      first.to_s.should eq(second.to_s)
      AnalysisReports.tables(grammar, states).should eq(before)
      states.states.each { |state| first.to_s.should contain("State #{state.id}\n") }
      states.states.each do |state|
        state.annotation_list.each do |annotation_entry|
          annotation_entry.to_s.should eq(String.build { |io| io << annotation_entry })
          annotation_entry.to_s.should contain("Token: #{annotation_entry.token.name}, Actions:")
        end
      end
    end
  end
end

{
  ["--report=states", "--report=terms"] => {:grammar => true, :states => true, :terms => true},
  ["--report=all", "--report=none"]     => {} of Symbol => Bool,
  ["--report=none", "--report=states"]  => {:states => true},
}.each do |flags, expected|
  it "accumulates and resets report flags #{flags.inspect}" do
    options = Lrama::OptionParser.parse(flags + ["spec/fixtures/analysis_reports/split.y"])
    options.report_opts.should eq(expected)
    options.y.close
  end
end

it "derives the report basename by removing only the grammar extension" do
  options = Lrama::OptionParser.parse(["--report=ielr", "spec/fixtures/analysis_reports/split.y"])
  options.report_file.should eq("spec/fixtures/analysis_reports/split.output")
  options.y.close
end

it "retains the native explicit-rule trace alias in CLI output" do
  directory = "temp/analysis-reports-native/#{Process.pid}-#{Random.rand(1_000_000)}"
  Dir.mkdir_p(directory)
  input = "#{directory}/input.y"
  File.write(input, "%%\nstart: 'a' empty;\nempty: %empty;\n")
  errors = IO::Memory.new
  output = IO::Memory.new
  Lrama::CLI.run(["--trace=only-explicit-rules", "-o", "#{directory}/parser.cr", input], output, errors).should eq(0)
  output.to_s.should be_empty
  errors.to_s.should eq("Grammar rules:\n$accept -> start YYEOF\nstart -> 'a' empty\nempty -> ε\n")
end

it "rejects invalid report selection before replacing parser or report files" do
  directory = "temp/analysis-reports-native/#{Process.pid}-#{Random.rand(1_000_000)}"
  Dir.mkdir_p(directory)
  output_path = "#{directory}/parser.cr"
  report_path = "#{directory}/chosen.output"
  File.write(output_path, "existing parser\n")
  File.write(report_path, "existing report\n")
  errors = IO::Memory.new
  Lrama::CLI.run(["--report=invalid", "--report-file=#{report_path}", "-o", output_path, "spec/fixtures/analysis_reports/split.y"], IO::Memory.new, errors).should eq(1)
  errors.to_s.should contain("Invalid report option \"invalid\".")
  File.read(output_path).should eq("existing parser\n")
  File.read(report_path).should eq("existing report\n")
end
