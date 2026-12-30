require "json"
require File.expand_path("lib/lrama", ARGV[0] || File.expand_path("../../lrama", __dir__))

def trivia_site(location)
  [location.first_line, location.first_column, location.last_line, location.last_column]
end

fixture = JSON.parse(File.read("spec/fixtures/lexer_trivia/cases.json"))
fixture["lexical"].each do |entry|
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("trivia.y", entry["text"]))
  tokens = []
  message = nil
  begin
    while token = lexer.next_token
      tokens << JSON.parse([token[0].to_s, token[1].s_value, trivia_site(token[1].location)].to_json)
    end
  rescue => error
    message = error.message
  end
  puts ["lex", entry["name"], tokens, message].to_json
end
fixture["parsed"].each do |entry|
  message = nil
  builders = nil
  begin
    grammar = Lrama::Parser.new(entry["text"], "parsed.y").parse
    builders = grammar.rule_builders.map { |builder| [builder.lhs&.name, builder.lhs_alias_name, builder.line, builder.lhs_location&.then { |site| trivia_site(site) }, builder.rhs.size] }
  rescue => error
    message = error.message
  end
  puts ["parsed", entry["name"], builders, message].to_json
end
