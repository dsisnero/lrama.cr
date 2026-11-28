%{
require "../../src/lrama/runtime"
%}

%token WORD LITERAL NUMBER EQ EQEQ HASH SELECT
%lexer {
  keywords case_insensitive SELECT
  skip /[ \t\r\n]+/
  skip /#+/
  token WORD /[a-z]+/ string keyword
  token LITERAL "if"
  token NUMBER /[0-9]+/ int
  token EQ "="
  token EQEQ "=="
  token HASH "#"
}
%%
start: WORD ;
%%
lexer = ParserLexer.new(STDIN.gets_to_end)
names = {
  Parser::YYSYMBOL_WORD => "WORD",
  Parser::YYSYMBOL_LITERAL => "LITERAL",
  Parser::YYSYMBOL_NUMBER => "NUMBER",
  Parser::YYSYMBOL_EQ => "EQ",
  Parser::YYSYMBOL_EQEQ => "EQEQ",
  Parser::YYSYMBOL_HASH => "HASH",
  Parser::YYSYMBOL_SELECT => "SELECT",
}
begin
  loop do
    token = lexer.next_token
    if token.sym == Parser::YYEOF
      raise "Unstable EOF" unless lexer.next_token.sym == Parser::YYEOF
      puts "EOF"
      break
    end
    puts "#{names[token.sym]}:#{token.value.inspect}"
  end
rescue error
  puts "error:#{error.message}"
end
