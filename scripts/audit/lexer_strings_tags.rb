require "json"
require_relative "../../lrama/lib/lrama"

def strings_tags_site(location)
  [location.first_line, location.first_column, location.last_line, location.last_column]
end

def strings_tags_references(code)
  code.references.map { |ref| [ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag&.s_value, ref.first_column, ref.last_column] }
end

fixture = JSON.parse(File.read("spec/fixtures/lexer_strings_tags/cases.json"))
fixture["lexical"].each do |entry|
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("lexer.y", entry["text"]))
  tokens = []
  message = nil
  begin
    while token = lexer.next_token
      value = token[1]
      member = value.is_a?(Lrama::Lexer::Token::Tag) ? value.member : nil
      tokens << JSON.parse([token[0].to_s, value.s_value, strings_tags_site(value.location), member].to_json)
    end
  rescue => error
    message = error.message
  end
  puts [entry["name"], tokens, message].to_json
end
fixture["parsed"].each do |entry|
  phase = "parse"
  message = nil
  grammar = nil
  begin
    grammar = Lrama::Parser.new(entry["text"], "parsed.y").parse
    # Observable in rescue; Ameba does not follow the exception path.
    # ameba:disable Lint/UselessAssign
    phase = "prepare"
    grammar.prepare
    grammar.validate!
    phase = "complete"
  rescue => error
    message = error.message
  end
  rule = grammar&.rules&.last
  puts [entry["name"], phase, message, grammar&.terms&.map { |sym| [sym.name, sym.alias_name, sym.tag&.s_value] }, rule&.rhs&.map { |sym| [sym.name, sym.tag&.s_value] }, rule&.token_code&.then { |code| strings_tags_references(code) }].to_json
end
fixture["references"].each_with_index do |entry, index|
  text = entry
  file = Lrama::Lexer::GrammarFile.new("action.y", text)
  location = Lrama::Lexer::Location.new(grammar_file: file, first_line: 1, first_column: 0, last_line: 1, last_column: text.size)
  code = Lrama::Lexer::Token::UserCode.new(s_value: text, location: location)
  first = code.references
  puts ["references", index, first.equal?(code.references), strings_tags_references(code)].to_json
end
