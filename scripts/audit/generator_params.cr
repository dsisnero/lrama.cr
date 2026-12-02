require "json"
require "../../src/lrama"

%w[zero single multiple common empty].each do |name|
  text = File.read("spec/fixtures/generator_params/#{name}.y")
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("#{name}.y", text))).parse
  puts [name, grammar.parse_params, grammar.lex_params].to_json
end
