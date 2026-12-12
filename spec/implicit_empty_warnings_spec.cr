require "./spec_helper"
require "./support/implicit_empty"

[false, true].each do |enabled|
  it "reports the original empty-rule location with warnings=#{enabled}" do
    source = "%{\n// Prologue\n%}\n%union {\n    int i;\n}\n%token <i> tNUMBER\n%%\nprogram: /* empty */\n        | tNUMBER\n        ;\n"
    grammar = ImplicitEmptyCases.parse(source, "states/empty.y")
    states = ImplicitEmptyCases.prepare(grammar)
    output = IO::Memory.new
    Lrama::Warnings.new(Lrama::Logger.new(output), enabled).warn(grammar, states)
    expected = "warning: states/empty.y:9:0: empty rule for program without %empty\n   9 | program: /* empty */\n     | ^~~~~~~\n"
    output.to_s.should eq(enabled ? expected : "")
  end
end

JSON.parse(File.read("spec/fixtures/implicit_empty/cases.json")).as_a.each do |entry|
  [false, true].each do |enabled|
    it "selects empty builders in #{entry["name"].as_s} with warnings=#{enabled}" do
      grammar = ImplicitEmptyCases.parse(entry["source"].as_s)
      ImplicitEmptyCases.prepare(grammar)
      output = IO::Memory.new
      logger = ImplicitEmptyCases::Logger.new(output)
      Lrama::Warnings::ImplicitEmpty.new(logger, enabled).warn(grammar)
      logger.messages.size.should eq(enabled ? entry["count"].as_i : 0)
      logger.messages.each do |message|
        message.should start_with("empty.y:")
        message.should contain("empty rule for ")
        message.should_not contain("warning:")
        message.should_not end_with("\n")
      end
    end
  end
end

it "keeps builder metadata and warning history stable across invocations" do
  grammar = ImplicitEmptyCases.parse("%%\nstart: first second;\nfirst: ;\nsecond: ;\n")
  ImplicitEmptyCases.prepare(grammar)
  before = ImplicitEmptyCases.snapshot(grammar)
  output = IO::Memory.new
  logger = ImplicitEmptyCases::Logger.new(output)
  warning = Lrama::Warnings::ImplicitEmpty.new(logger, true)
  warning.warn(grammar)
  messages = logger.messages.dup
  rendered = output.to_s.dup
  warning.warn(grammar)
  logger.messages.should eq(messages + messages)
  output.to_s.should eq(rendered + rendered)
  ImplicitEmptyCases.snapshot(grammar).should eq(before)
end

[false, true].each do |enabled|
  it "routes complete empty-rule CLI diagnostics with warnings=#{enabled}" do
    directory = "temp/implicit-empty-cli/#{Process.pid}-#{Random.rand(1_000_000)}"
    Dir.mkdir_p(directory)
    input = "#{directory}/input.y"
    output = "#{directory}/parser.cr"
    File.write(input, "%%\nstart: ;\n")
    arguments = ["-o", output, input]
    arguments.unshift("-W") if enabled
    errors = IO::Memory.new
    stdout = IO::Memory.new
    Lrama::CLI.run(arguments, stdout, errors).should eq(0)
    stdout.to_s.should be_empty
    File.read(output).should contain("class Parser < Lrama::Runtime::Parser")
    expected = "warning: #{input}:2:0: empty rule for start without %empty\n   2 | start: ;\n     | ^~~~~\n"
    errors.to_s.should eq(enabled ? expected : "")
  end
end
