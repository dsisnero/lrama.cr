require "./spec_helper"

private def redeclaration_states(declarations : String)
  text = "#{declarations}\n%%\nstart: PLUS;\n"
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("redeclared_token.y", text))).parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  {grammar, states}
end

[false, true].each do |enabled|
  {
    "%token PLUS\n%token PLUS"                => ["symbol PLUS redeclared"],
    "%token PLUS \"+\"\n%token PLUS \"+\""    => ["symbol PLUS redeclared", "symbol \"+\" used more than once as a literal string"],
    "%token PLUS \"+\"\n%token PLUS \"plus\"" => ["symbol PLUS redeclared", "symbol PLUS given more than one literal string"],
    "%left PLUS\n%token PLUS \"+\""           => [] of String,
  }.each do |declarations, messages|
    it "reports token redeclarations with warnings=#{enabled}: #{declarations.inspect}" do
      grammar, states = redeclaration_states(declarations)
      errors = IO::Memory.new
      Lrama::Warnings.new(Lrama::Logger.new(errors), enabled).warn(grammar, states)
      messages.each do |message|
        errors.to_s.should contain("redeclared_token.y:2:")
        errors.to_s.scan(Regex.new(Regex.escape(message))).size.should eq(1)
      end
      errors.to_s.should_not contain("symbol PLUS redeclared") if messages.empty?
    end
  end
end

require "./support/token_redeclarations"

describe "Token warning history and ownership" do
  it "anchors every repeated declaration to the first span and retains the first alias" do
    grammar, _ = TokenRedeclarationCases.build("%token PLUS \"+\"\n%token PLUS \"-\"\n%token PLUS \"-\"\n%%\nstart: PLUS;\n")
    logger = TokenRedeclarationCases::Logger.new(IO::Memory.new)
    Lrama::Warnings::TokenRedeclarations.new(logger).warn(grammar)
    logger.messages.size.should eq(4)
    logger.messages.all?(&.ends_with?("\n")).should be_true
    logger.messages.first.should contain("\n\nredeclarations.y:1:7: previous declaration")
    [logger.messages[0], logger.messages[2]].each do |message|
      message.should contain("redeclarations.y:1:7: previous declaration")
    end
    logger.messages[1].should contain("given more than one literal string")
    logger.messages[3].should contain("given more than one literal string")
  end

  it "restarts history per invocation without changing prepared symbols or messages" do
    grammar, _ = redeclaration_states("%token PLUS \"+\"\n%token PLUS \"+\"")
    before = TokenRedeclarationCases.snapshot(grammar)
    logger = TokenRedeclarationCases::Logger.new(IO::Memory.new)
    warning = Lrama::Warnings::TokenRedeclarations.new(logger)
    warning.warn(grammar)
    first = logger.messages.dup
    warning.warn(grammar)
    logger.messages.should eq(first + first)
    TokenRedeclarationCases.snapshot(grammar).should eq(before)
  end

  it "reports both duplicates in one declaration block in token order" do
    grammar, _ = redeclaration_states("%token PLUS PLUS PLUS")
    logger = TokenRedeclarationCases::Logger.new(IO::Memory.new)
    Lrama::Warnings::TokenRedeclarations.new(logger).warn(grammar)
    logger.messages.size.should eq(2)
    logger.messages[0].should contain("redeclared_token.y:1:12: symbol PLUS redeclared")
    logger.messages[1].should contain("redeclared_token.y:1:17: symbol PLUS redeclared")
  end
end

[false, true].each do |enabled|
  [false, true].each do |conflict|
    it "routes CLI redeclarations before conflicts with warnings=#{enabled}, conflict=#{conflict}" do
      directory = "temp/token-redeclarations-cli/#{Process.pid}-#{Random.rand(1_000_000)}"
      Dir.mkdir_p(directory)
      input = "#{directory}/input.y"
      output = "#{directory}/parser.cr"
      rhs = conflict ? "start start | PLUS" : "PLUS"
      File.write(input, "%token PLUS\n%token PLUS\n%%\nstart: #{rhs};\n")
      arguments = ["-o", output, input]
      arguments.unshift("-W") if enabled
      errors = IO::Memory.new
      stdout = IO::Memory.new
      Lrama::CLI.run(arguments, stdout, errors).should eq(0)
      stdout.to_s.should be_empty
      File.read(output).should contain("class Parser < Lrama::Runtime::Parser")
      errors.to_s.should contain("warning: #{input}:2:7: symbol PLUS redeclared")
      errors.to_s.should contain("#{input}:1:7: previous declaration")
      if conflict && enabled
        lines = errors.to_s.lines
        lines.first.should contain("redeclared")
        lines[-2].should eq("warning: shift/reduce conflicts: 1 found")
        lines.last.should eq("note: rerun with option '-Wcounterexamples' to generate conflict counterexamples")
      else
        errors.to_s.should_not contain("shift/reduce conflicts")
      end
    end
  end
end
