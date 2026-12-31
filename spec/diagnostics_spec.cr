require "./spec_helper"
require "./support/diagnostics"

{
  "name-terminal"    => ["parameterized rule name \"option\" conflicts with symbol name"],
  "name-nonterminal" => ["parameterized rule name \"start\" conflicts with symbol name"],
  "name-multiple"    => ["parameterized rule name \"option\" conflicts with symbol name", "parameterized rule name \"separated\" conflicts with symbol name"],
  "name-none"        => [] of String,
  "redefined"        => ["parameterized rule redefined: foo(X)", "parameterized rule redefined: foo(Y)"],
  "required"         => ["currently, %require is simply valid as a grammar but does nothing"],
}.each do |name, expected|
  [false, true].each do |enabled|
    it "reports exact #{name} diagnostics with warnings=#{enabled}" do
      entry = JSON.parse(File.read("spec/fixtures/diagnostics/cases.json")).as_a.find { |item| item["name"].as_s == name } || raise "Missing case"
      grammar, states = DiagnosticCases.build(entry["source"].as_s)
      logger = DiagnosticCases::Logger.new(IO::Memory.new)
      if name.starts_with?("name-")
        Lrama::Warnings::NameConflicts.new(logger, enabled).warn(grammar)
      else
        Lrama::Warnings.new(logger, enabled).warn(grammar, states)
      end
      logger.messages.should eq(enabled ? expected : [] of String)
    end
  end
end

it "passes CLI definitions through before conflict validation" do
  directory = "temp/diagnostics-cli/#{Process.pid}-#{Random.rand(1_000_000)}"
  Dir.mkdir_p(directory)
  input = "#{directory}/input.y"
  output = "#{directory}/parser.cr"
  File.write(input, "%expect 0\n%%\nstart: 'a' first 'd' | 'b' first 'e' | 'a' second 'e' | 'b' second 'd';\nfirst: 'c';\nsecond: 'c';\n")
  errors = IO::Memory.new
  Lrama::CLI.run(["--define=lr.type=ielr", "-o", output, input], IO::Memory.new, errors).should eq(0)
  errors.to_s.should be_empty
  File.exists?(output).should be_true
end

JSON.parse(File.read("spec/fixtures/diagnostics/cases.json")).as_a.each do |entry|
  [false, true].each do |ielr|
    [false, true].each do |enabled|
      it "combines all warning components for #{entry["name"].as_s}, IELR=#{ielr}, warnings=#{enabled}" do
        grammar, states = DiagnosticCases.build(entry["source"].as_s)
        states.compute_ielr if ielr
        separate = DiagnosticCases.components(grammar, states, enabled)
        output = IO::Memory.new
        logger = DiagnosticCases::Logger.new(output)
        warning = Lrama::Warnings.new(logger, enabled)
        warning.warn(grammar, states)
        messages = logger.messages.dup
        logger.messages.should eq(separate.flatten)
        logger.messages.should eq(separate.first) unless enabled
        warning.warn(grammar, states)
        logger.messages.should eq(messages + messages)
        rendered = String.build do |io|
          separate.each_with_index do |component, index|
            component.each { |message| io << "warning: #{message}\n" }
            if index == 1 && !component.empty?
              io << "note: rerun with option '-Wcounterexamples' to generate conflict counterexamples\n"
            end
          end
        end
        output.to_s.should eq(rendered * 2)
      end
    end
  end
end

it "collects terminal aliases but does not treat nonterminal aliases as names" do
  grammar, _ = DiagnosticCases.build("%token NUM\n%rule aliased(X): X;\n%%\nstart: NUM;\n")
  term = grammar.terms.find { |symbol| symbol.name == "NUM" } || raise "Missing terminal"
  nterm = grammar.nterms.find { |symbol| symbol.name == "start" } || raise "Missing nonterminal"
  nterm.alias_name = "aliased"
  logger = DiagnosticCases::Logger.new(IO::Memory.new)
  warning = Lrama::Warnings::NameConflicts.new(logger, true)
  warning.warn(grammar)
  logger.messages.should be_empty
  term.alias_name = "aliased"
  warning.warn(grammar)
  logger.messages.should eq(["parameterized rule name \"aliased\" conflicts with symbol name"])
end

it "keeps Required disabled by default and accepts ignored compatibility keywords" do
  grammar, _ = DiagnosticCases.build("%require \"3.0\"\n%%\nstart: %empty;\n")
  logger = DiagnosticCases::Logger.new(IO::Memory.new)
  Lrama::Warnings::Required.new(logger, compatibility: "ignored").warn(grammar)
  logger.messages.should be_empty
  Lrama::Warnings::Required.new(logger, true, compatibility: 1).warn(grammar)
  logger.messages.should eq(["currently, %require is simply valid as a grammar but does nothing"])
end

it "initializes grammar locations and definitions while preserving directive precedence" do
  definitions = {"lr.type" => "ielr", "custom" => "retained"}
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("options.y", "%define lr.type lalr\n%%\nstart: %empty;\n")), true, definitions).parse
  grammar.locations?.should be_true
  grammar.define.should eq({"lr.type" => "lalr", "custom" => "retained"})
  definitions.should eq({"lr.type" => "ielr", "custom" => "retained"})
end

[[] of String, ["-W"], ["--warnings"], ["-W", "--warnings"]].each do |flags|
  it "parses diagnostic flags #{flags.inspect} with long definition values" do
    arguments = flags + ["--define=lr.type=ielr,custom=value", "--locations", "spec/fixtures/implicit_empty/native.y"]
    options = Lrama::OptionParser.parse(arguments)
    options.warnings?.should eq(!flags.empty?)
    options.locations?.should be_true
    options.define.should eq({"lr.type" => "ielr,custom=value"})
    options.y.close
  end
end

["--not-a-real-option", "--define", "--skeleton=missing-diagnostics-template.ecr"].each do |flag|
  it "returns an error without warning or replacing output when #{flag} fails" do
    directory = "temp/diagnostics-cli/#{Process.pid}-#{Random.rand(1_000_000)}"
    Dir.mkdir_p(directory)
    input = "#{directory}/input.y"
    output = "#{directory}/parser.cr"
    File.write(input, "%require \"3.0\"\n%%\nstart: ;\n")
    File.write(output, "existing output\n")
    arguments = ["-W", "-o", output, flag]
    arguments << input unless flag == "--define"
    errors = IO::Memory.new
    stdout = IO::Memory.new
    Lrama::CLI.run(arguments, stdout, errors).should eq(1)
    errors.to_s.should_not be_empty
    errors.to_s.should_not contain("currently, %require")
    errors.to_s.should_not contain("empty rule for")
    stdout.to_s.should be_empty
    File.read(output).should eq("existing output\n")
  end
end
