require "json"
require "../../src/lrama"

def directive_site(location)
  [location.first_line, location.first_column, location.last_line, location.last_column]
end

fixture = JSON.parse(File.read("spec/fixtures/lexer_directives/cases.json"))
fixture[ARGV.includes?("--native") ? "native" : "shared"].as_a.each do |entry|
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("directive.y", entry["text"].as_s))
  tokens = [] of JSON::Any
  message = nil
  begin
    while token = lexer.next_token
      value = token[1]
      payload = value.is_a?(Lrama::Lexer::Token::Int) ? value.value : value.s_value
      tokens << JSON.parse([token[0].to_s, payload, directive_site(value.location)].to_json)
    end
  rescue error : Exception
    message = error.message
  end
  puts ["lex", entry["name"].as_s, tokens, message].to_json
end
