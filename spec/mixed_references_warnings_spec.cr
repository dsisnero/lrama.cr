require "./spec_helper"
require "./support/mixed_references"

JSON.parse(File.read("spec/fixtures/mixed_references/cases.json")).as_a.each do |entry|
  it "classifies mixed references: #{entry["name"].as_s}" do
    grammar, states = MixedReferenceCases.build(entry["source"].as_s)
    logger = MixedReferenceCases::Logger.new(IO::Memory.new)
    Lrama::Warnings.new(logger, entry["enabled"].as_bool).warn(grammar, states)
    messages = logger.messages.select(&.includes?("mixes positional and named references"))
    messages.size.should eq(entry["count"].as_i)
  end
end

describe Lrama::Warnings::MixedReferences do
  it "keeps distinct equal-valued rule groups separate" do
    grammar, _ = MixedReferenceCases.build("%token NUM\n%%\nexpr: NUM[left] { $1; $left; };\n")
    template = grammar.rules.last
    first = Lrama::Grammar::Rule.new(lhs: template.lhs, rhs: template.rhs, token_code: template.token_code)
    second = Lrama::Grammar::Rule.new(lhs: template.lhs, rhs: template.rhs, token_code: template.token_code)
    first.should eq(second)
    first.same?(second).should be_false
    grammar.rules.clear
    grammar.rules.concat([first, second])
    logger = MixedReferenceCases::Logger.new(IO::Memory.new)
    Lrama::Warnings::MixedReferences.new(logger, true).warn(grammar)
    logger.messages.should eq(["rule `expr: NUM` mixes positional and named references; use named references consistently"] * 2)
  end

  it "combines usage only when original rule objects are identical" do
    grammar, _ = MixedReferenceCases.build("%token NUM\n%%\nexpr: NUM[left] { $1; } | NUM[right] NUM { $right; };\n")
    first_action, second_action = grammar.rules.select(&.token_code)
    first_original = Lrama::Grammar::Rule.new(lhs: first_action.lhs, rhs: first_action.rhs)
    second_original = Lrama::Grammar::Rule.new(lhs: first_action.lhs, rhs: first_action.rhs)
    first_original.should eq(second_original)
    first_action.original_rule = first_original
    second_action.original_rule = second_original
    logger = MixedReferenceCases::Logger.new(IO::Memory.new)
    warning = Lrama::Warnings::MixedReferences.new(logger, true)
    warning.warn(grammar)
    logger.messages.should be_empty
    second_action.original_rule = first_original
    warning.warn(grammar)
    logger.messages.should eq(["rule `expr: NUM` mixes positional and named references; use named references consistently"])
  end

  it "ignores unsupported reference types and unclassified references" do
    grammar, _ = MixedReferenceCases.build("%token NUM\n%%\nexpr: NUM { $1; };\n")
    code = grammar.rules.last.token_code || raise "Missing action"
    references = code.references
    references << Lrama::Grammar::Reference.new(:other, 0, 2, name: "named")
    references << Lrama::Grammar::Reference.new(:dollar, 0, 2)
    logger = MixedReferenceCases::Logger.new(IO::Memory.new)
    Lrama::Warnings::MixedReferences.new(logger, true).warn(grammar)
    logger.messages.should be_empty
  end
end

[false, true].each do |enabled|
  it "routes mixed references through CLI with warnings=#{enabled} after token warnings" do
    directory = "temp/mixed-references-cli/#{Process.pid}-#{Random.rand(1_000_000)}"
    Dir.mkdir_p(directory)
    input = "#{directory}/input.y"
    output = "#{directory}/parser.cr"
    File.write(input, "%token NUM\n%token NUM\n%%\nexpr[result]: NUM[left] { $result = $1; };\n")
    arguments = ["-o", output, input]
    arguments.unshift("-W") if enabled
    errors = IO::Memory.new
    stdout = IO::Memory.new
    Lrama::CLI.run(arguments, stdout, errors).should eq(0)
    stdout.to_s.should be_empty
    File.read(output).should contain("class Parser < Lrama::Runtime::Parser")
    errors.to_s.lines.first.should contain("symbol NUM redeclared")
    if enabled
      errors.to_s.lines.last.should eq("warning: rule `expr: NUM` mixes positional and named references; use named references consistently")
    else
      errors.to_s.should_not contain("mixes positional and named references")
    end
  end
end
