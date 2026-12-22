require "./spec_helper"

private def cli_lifecycle_options(flags : Array(String))
  Lrama::OptionParser.parse(flags + ["-", "virtual.y"])
end

it "preserves a bare CLI define as a present key with nil value" do
  options = cli_lifecycle_options(["--define=feature"])
  options.define.has_key?("feature").should be_true
  options.define["feature"].should be_nil
end

it "distinguishes an explicitly empty define from a bare define" do
  options = cli_lifecycle_options(["--define=feature="])
  options.define.has_key?("feature").should be_true
  options.define["feature"].should eq("")
end

it "preserves commas and further equals signs inside a define value" do
  options = cli_lifecycle_options(["--define=feature=one,two=3"])
  options.define.to_a.should eq([{"feature", "one,two=3"}])
end

it "preserves a literal comma-containing bare define key" do
  options = cli_lifecycle_options(["--define=first,second"])
  options.define.keys.should eq(["first,second"])
  options.define["first,second"].should be_nil
end

it "preserves an empty define argument as a nil key and value through grammar parsing" do
  options = cli_lifecycle_options(["--define="])
  options.define.to_a.should eq([{nil, nil}])
  file = Lrama::Lexer::GrammarFile.new("virtual.y", "%%\nstart:;\n")
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file), false, options.define).parse
  grammar.define.to_a.should eq([{nil, nil}])
end

it "shares canonical option defines with the parsed grammar and later edits" do
  options = cli_lifecycle_options(["--define=feature=cli"])
  file = Lrama::Lexer::GrammarFile.new("virtual.y", "%define feature grammar\n%%\nstart:;\n")
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file), false, options.define).parse
  grammar.define.same?(options.define).should be_true
  options.define["feature"].should eq("grammar")
  options.define["later"] = nil
  grammar.define.has_key?("later").should be_true
end

it "preserves option/define identity and argv consumption across parser reuse" do
  parser = Lrama::OptionParser.new
  first_args = ["--define=first=one", "--define=second", "-", "first.y", "remaining"]
  first = parser.parse(first_args)
  defines = first.define
  first_args.should eq(["remaining"])
  second_args = ["--define=first", "--define=third=", "-", "second.y"]
  second = parser.parse(second_args)
  second.same?(first).should be_true
  second.define.same?(defines).should be_true
  defines.to_a.should eq([{"first", nil}, {"second", nil}, {"third", ""}])
  first.grammar_file.should eq("second.y")
  second_args.should be_empty
end

it "distinguishes an explicit empty header or diagram file from an omitted value" do
  header = cli_lifecycle_options(["--header="])
  header.header?.should be_true
  header.header_file.should eq("")

  diagram = cli_lifecycle_options(["--diagram="])
  diagram.diagram?.should be_true
  diagram.diagram_file.should eq("")
end

it "derives report and header names with the source last-extension rule" do
  Dir.mkdir_p("temp/cli-lifecycle")
  File.write("temp/cli-lifecycle/trailing.", "%%\nstart: 'a';\n")
  header = cli_lifecycle_options(["-H", "-o", "temp/cli-lifecycle/parse.", "--report=states"])
  header.header_file.should eq("temp/cli-lifecycle/parse.h")
  header.report_file.should eq("./virtual.output")

  dotted = cli_lifecycle_options(["-H", "-o", "temp/cli-lifecycle/.a.b"])
  dotted.header_file.should eq("temp/cli-lifecycle/.a.h")

  report = cli_lifecycle_options(["--report=states", "temp/cli-lifecycle/trailing."])
  report.report_file.should eq("temp/cli-lifecycle/trailing.output")
  report.y.close
end

it "resets or retains the header file across reused parser calls as source does" do
  parser = Lrama::OptionParser.new
  first = parser.parse(["-Hcustom.h", "-", "first.y"])
  first.header_file.should eq("custom.h")
  second = parser.parse(["-d", "-o", "second.c", "-", "second.y"])
  second.header_file.should eq("custom.h")
  third = parser.parse(["-H", "-o", "third.c", "-", "third.y"])
  third.header_file.should eq("./third.h")
end

it "retains the existing input stream when a reused parser selects named STDIN" do
  Dir.mkdir_p("temp/cli-lifecycle")
  path = "temp/cli-lifecycle/reuse.y"
  File.write(path, "%%\nstart: 'a';\n")
  parser = Lrama::OptionParser.new
  first = parser.parse([path])
  input = first.y
  begin
    second = parser.parse(["-", "virtual.y"])
    second.same?(first).should be_true
    second.grammar_file.should eq("virtual.y")
    second.y.same?(input).should be_true
    input.closed?.should be_false
  ensure
    input.close
  end
end

{% for optional in ["header", "diagram", "cst"] %}
  it "preserves --{{ optional.id }}= as a positional filename after the option terminator" do
    Dir.mkdir_p("temp/cli-lifecycle/operands")
    Dir.cd("temp/cli-lifecycle/operands") do
      filename = "--{{ optional.id }}="
      File.write(filename, "%%\nstart:;\n")
      argv = ["--", filename, "remaining"]
      options = Lrama::OptionParser.parse(argv)
      begin
        options.grammar_file.should eq(filename)
        options.y.gets_to_end.should eq("%%\nstart:;\n")
        argv.should eq(["remaining"])
      ensure
        options.y.close
      end
    end
  end

  it "preserves --{{ optional.id }}= as a required output argument, including short bundles" do
    ["-o", "--output", "-vo"].each do |flag|
      options = cli_lifecycle_options([flag, "--{{ optional.id }}="])
      options.outfile.should eq("--{{ optional.id }}=")
    end
  end
{% end %}

it "keeps native partial argv consumption when a later option is invalid" do
  argv = ["--locations", "--header=", "--not-real-option", "-", "virtual.y"]
  expect_raises(::OptionParser::InvalidOption) { Lrama::OptionParser.parse(argv) }
  argv.should eq(["--not-real-option", "-", "virtual.y"])
end

it "preserves original argv when a required argument is missing before deletion" do
  argv = ["--header=", "--output"]
  expect_raises(::OptionParser::MissingOption) { Lrama::OptionParser.parse(argv) }
  argv.should eq(["--header=", "--output"])
end

it "keeps explicit empty optional arguments distinct across interspersed and bundled options" do
  options = cli_lifecycle_options(["--header=", "-vH", "--diagram=", "--cst="])
  options.header_file.should eq("./y.tab.h")
  options.diagram_file.should eq("")
  options.cst_file.should eq("")
end
