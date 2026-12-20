require "../../src/lrama"

File.open(ARGV[0], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  {"Original" => 11, "Replaced" => 23}.each do |suffix, value|
    text = File.read("spec/fixtures/declaration_code/native.y")
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("native.y", text))).parse
    if suffix == "Replaced"
      printer = grammar.printers.first
      printer.ident_or_tags = grammar.printers.first.ident_or_tags.dup
      printer.token_code = Lrama::Lexer::Token::UserCode.new("updated($$);", printer.token_code.location)
      printer.lineno = 99
      original = grammar.error_tokens.first
      code = Lrama::Lexer::Token::UserCode.new("$$ = #{value};", original.token_code.location)
      grammar.error_tokens = [Lrama::Grammar::ErrorToken.new(original.ident_or_tags, code, original.lineno)]
    end
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr if ARGV.includes?("--ielr")
    name = "Declaration#{suffix}"
    Lrama::Generator::Crystal.new(grammar, Lrama::TableBuilder.new(states, grammar).to_tables, name, true).render(output)
    output.puts "class #{name}"
    output.puts "  def repair_probe : Lrama::Runtime::Token"
    output.puts "    build_repair_token(YYSYMBOL_NUM)"
    output.puts "  end"
    output.puts "  protected def on_error(token : Lrama::Runtime::Token)"
    output.puts "    puts \"syntax\""
    output.puts "  end"
    output.puts "end"
    output.puts "puts #{suffix.inspect}"
    output.puts "puts \"repair=\" + #{name}.new.repair_probe.value.to_s"
    ["4;", ";", ""].each do |input|
      output.puts "puts \"input=\" + #{input.inspect}.inspect"
      output.puts "puts \"status=\" + #{name}.new.parse(#{name}Lexer.new(#{input.inspect})).to_s"
    end
  end
end
