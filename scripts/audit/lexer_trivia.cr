require "json"
require "../../src/lrama"

def trivia_site(location)
  [location.first_line, location.first_column, location.last_line, location.last_column]
end

fixture = JSON.parse(File.read("spec/fixtures/lexer_trivia/cases.json"))
fixture["lexical"].as_a.each do |entry|
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("trivia.y", entry["text"].as_s))
  tokens = [] of JSON::Any
  message = nil
  begin
    while token = lexer.next_token
      value = token[1]
      payload = value.is_a?(Lrama::Lexer::Token::Int) ? value.value : value.s_value
      tokens << JSON.parse([token[0].to_s, payload, trivia_site(value.location)].to_json)
    end
  rescue error : Exception
    message = error.message
  end
  puts ["lex", entry["name"].as_s, tokens, message].to_json
end
fixture["parsed"].as_a.each do |entry|
  message = nil
  builders = nil
  begin
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("parsed.y", entry["text"].as_s))).parse
    builders = grammar.rule_builders.map { |builder| [builder.lhs.try(&.name), builder.lhs_alias_name, builder.line, builder.lhs_location.try { |site| trivia_site(site) }, builder.rhs.size] }
  rescue error : Exception
    message = error.message
  end
  puts ["parsed", entry["name"].as_s, builders, message].to_json
end
