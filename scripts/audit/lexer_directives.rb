require "json"
require_relative "../../lrama/lib/lrama"

def directive_site(location)
  [location.first_line, location.first_column, location.last_line, location.last_column]
end

fixture = JSON.parse(File.read("spec/fixtures/lexer_directives/cases.json"))
fixture["shared"].each do |entry|
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("directive.y", entry["text"]))
  tokens = []
  message = nil
  begin
    while token = lexer.next_token
      tokens << JSON.parse([token[0].to_s, token[1].s_value, directive_site(token[1].location)].to_json)
    end
  rescue => error
    message = error.message
  end
  puts ["lex", entry["name"], tokens, message].to_json
end
