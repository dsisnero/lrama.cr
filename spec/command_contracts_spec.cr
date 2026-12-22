require "./spec_helper"

private class RecordingCommand < Lrama::Command
  getter events = [] of Symbol

  private def read_input : String
    events << :read_input
    super
  end

  private def build_grammar(text : String)
    events << :build_grammar
    super
  end

  private def merge_stdlib(grammar : Lrama::Grammar)
    events << :merge_stdlib
    super
  end

  private def prepare_grammar(grammar : Lrama::Grammar)
    events << :prepare_grammar
    super
  end

  private def compute_status(grammar : Lrama::Grammar)
    events << :compute_status
    super
  end

  private def render_reports(states : Lrama::States)
    events << :render_reports
    super
  end

  private def render_diagram(grammar : Lrama::Grammar)
    events << :render_diagram
    super
  end

  private def render_output(tables : Lrama::Generator::Crystal::Tables, grammar : Lrama::Grammar)
    events << :render_output
    super
  end
end

private def command_directory
  directory = "temp/command-contracts/#{Process.pid}-#{Random.rand(1_000_000)}"
  Dir.mkdir_p(directory)
  directory
end

describe Lrama::Command do
  it "executes the source workflow order and returns nil on success" do
    directory = command_directory
    input = "#{directory}/grammar.y"
    output = "#{directory}/parser.cr"
    report = "#{directory}/parser.output"
    diagram = "#{directory}/diagram.html"
    File.write(input, "%token A\n%%\nstart: A;\n")
    errors = IO::Memory.new
    command = RecordingCommand.new(
      ["--report=states", "--report-file=#{report}", "--diagram=#{diagram}", "-o", output, input],
      IO::Memory.new,
      errors
    )
    command.run.should be_nil
    command.events.should eq([
      :read_input, :build_grammar, :merge_stdlib, :prepare_grammar, :compute_status,
      :render_reports, :render_diagram, :render_output,
    ])
    errors.to_s.should be_empty
    File.read(output).should contain("class Parser")
    File.read(report).should contain("State 0")
    File.read(diagram).should contain("<section")
  end

  it "reads stdin-style input without closing STDIN and closes file inputs" do
    directory = command_directory
    input = "#{directory}/grammar.y"
    output = "#{directory}/parser.cr"
    File.write(input, "%token A\n%%\nstart: A;\n")
    command = Lrama::Command.new(["-o", output, input], IO::Memory.new, IO::Memory.new)
    command.run.should be_nil
    File.read(output).should contain("class Parser")

    original_stdin = STDIN.dup
    File.open(input) do |file|
      STDIN.reopen(file)
      command = Lrama::Command.new(["-o", output, "-", "virtual.y"], IO::Memory.new, IO::Memory.new)
      command.run.should be_nil
      STDIN.closed?.should be_false
    end
    STDIN.reopen(original_stdin)
    original_stdin.close
  end

  it "preserves existing output on render failure and validation errors" do
    directory = command_directory
    input = "#{directory}/grammar.y"
    output = "#{directory}/parser.cr"
    File.write(input, "%token A\n%%\nstart: A;\n")
    File.write(output, "existing output\n")
    command = Lrama::Command.new(
      ["-S", "custom-template.ecr", "-o", output, input],
      IO::Memory.new,
      IO::Memory.new
    )
    expect_raises(Exception, /Custom skeletons are not supported/) { command.run }
    File.read(output).should eq("existing output\n")

    conflict = "#{directory}/conflict.y"
    File.write(conflict, "%expect 0\n%%\nstart: start start | 'a';\n")
    errors = IO::Memory.new
    command = Lrama::Command.new(["-o", output, conflict], IO::Memory.new, errors)
    expect_raises(Lrama::States::ConflictError) { command.run }
    errors.to_s.should eq("error: shift/reduce conflicts: 1 found, 0 expected\n")
    File.read(output).should eq("existing output\n")
  end
end
