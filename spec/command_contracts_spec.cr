require "json"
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

private class FailingCommandInput < IO::Memory
  getter events = [] of Symbol

  def initialize(@failure : Symbol)
    super("%token A\n%%\nstart: A;\n".to_slice)
  end

  def gets_to_end : String
    events << :read
    raise "read failed" if @failure == :read
    super
  end

  def close : Nil
    events << :close
    raise "close failed" if @failure == :close
    super
  end
end

describe Lrama::Command do
  {% for failure in [:read, :close] %}
    it "preserves output and input state when {{ failure.id }} fails" do
      directory = command_directory
      output = "#{directory}/parser.cr"
      File.write(output, "existing output\n")
      input = FailingCommandInput.new({{ failure }})
      options = Lrama::Options.new
      options.y = input
      options.grammar_file = "virtual.y"
      options.outfile = output
      command = RecordingCommand.new(options, IO::Memory.new, IO::Memory.new)
      expect_raises(Exception, "{{ failure.id }} failed") { command.run }
      command.events.should eq([:read_input])
      input.events.should eq({{ failure == :read ? [:read] : [:read, :close] }})
      input.closed?.should be_false
      File.read(output).should eq("existing output\n")
    end
  {% end %}

  it "closes a file after reading invalid grammar and preserves output" do
    directory = command_directory
    path = "#{directory}/invalid.y"
    output = "#{directory}/parser.cr"
    File.write(path, "%%\nstart A;\n")
    File.write(output, "existing output\n")
    options = Lrama::Options.new
    input = File.open(path)
    options.y = input
    options.grammar_file = path
    options.outfile = output
    command = Lrama::Command.new(options, IO::Memory.new, IO::Memory.new)
    expect_raises(Exception, /parse error/) { command.run }
    input.closed?.should be_true
    File.read(output).should eq("existing output\n")
  end

  it "keeps named STDIN open on grammar and render failure" do
    directory = command_directory
    path = "#{directory}/input.y"
    output = "#{directory}/parser.cr"
    original_stdin = File.open(File::NULL, "r")
    original_stdin.reopen(STDIN)
    begin
      [true, false].each do |invalid|
        File.write(path, invalid ? "%%\nstart A;\n" : "%token A\n%%\nstart: A;\n")
        File.write(output, "existing output\n")
        File.open(path) do |file|
          STDIN.reopen(file)
          args = ["-o", output, "-", "virtual.y"]
          args.unshift("-S", "not-a-template") unless invalid
          command = Lrama::Command.new(args, IO::Memory.new, IO::Memory.new)
          expect_raises(Exception) { command.run }
          STDIN.closed?.should be_false
          File.read(output).should eq("existing output\n")
        end
      end
    ensure
      STDIN.reopen(original_stdin)
      original_stdin.close
    end
  end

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

    original_stdin = File.open(File::NULL, "r")
    original_stdin.reopen(STDIN)
    begin
      File.open(input) do |file|
        STDIN.reopen(file)
        command = Lrama::Command.new(["-o", output, "-", "virtual.y"], IO::Memory.new, IO::Memory.new)
        command.run.should be_nil
        STDIN.closed?.should be_false
      end
    ensure
      STDIN.reopen(original_stdin)
      original_stdin.close
    end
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

{% for filename, classname in {"42-parser.cr" => "Parser42Parser", "007.cr" => "Parser007"} %}
  it "generates a legal Crystal parser class for {{ filename.id }}" do
    directory = command_directory
    input = "#{directory}/grammar.y"
    output = "#{directory}/{{ filename.id }}"
    File.write(input, "%token A\n%%\nstart: A;\n")
    Lrama::Command.new(["-o", output, input], IO::Memory.new, IO::Memory.new).run.should be_nil
    File.read(output).should contain("class {{ classname.id }} < Lrama::Runtime::Parser")
  end
{% end %}

{% for name, filename in {"Int32" => "int32", "String" => "string", "Bool" => "bool", "Array" => "array", "NamedTuple" => "named_tuple", "NoReturn" => "no_return", "Lrama" => "lrama"} %}
  it "avoids the core {{ name.id }} constant in an output-derived parser name" do
    directory = command_directory
    input = "#{directory}/grammar.y"
    output = "#{directory}/{{ filename.id }}.cr"
    File.write(input, "%token A\n%%\nstart: A;\n")
    Lrama::Command.new(["-o", output, input], IO::Memory.new, IO::Memory.new).run.should be_nil
    File.read(output).should contain("class Parser{{ name.id }} < Lrama::Runtime::Parser")
  end
{% end %}

JSON.parse(File.read("spec/fixtures/command_semantic_names/cases.json")).as_a.each do |item|
  it "keeps generated names separate from semantic types: #{item["id"].as_s}" do
    directory = command_directory
    input = "#{directory}/grammar.y"
    output = "#{directory}/#{item["file"].as_s}"
    types = item["types"].as_a.map(&.as_s)
    grammar = "%token A\n%type <#{types.first}> start\n"
    types.skip(1).each_with_index { |name, index| grammar += "%token <#{name}> EXTRA#{index}\n" }
    grammar += "%lexer {\n token A \"a\"\n}\n" unless item["lexer"]?.try(&.as_bool) == false
    grammar += "%%\nstart: A;\n"
    File.write(input, grammar)
    Lrama::Command.new(["-o", output, input], IO::Memory.new, IO::Memory.new).run.should be_nil
    File.read(output).should contain("class #{item["expected"].as_s} <")
  end
end
