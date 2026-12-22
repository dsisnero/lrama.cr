require "json"
require "../../src/lrama"

def strings_tags_site(location)
  site = location || raise "Missing token location"
  [site.first_line, site.first_column, site.last_line, site.last_column]
end

def strings_tags_references(code)
  code.references.map { |ref| [ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value), ref.first_column, ref.last_column] }
end

fixture = JSON.parse(File.read("spec/fixtures/lexer_strings_tags/cases.json"))
fixture["lexical"].as_a.each do |entry|
  lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("lexer.y", entry["text"].as_s))
  tokens = [] of JSON::Any
  message = nil
  begin
    while token = lexer.next_token
      value = token[1]
      member = value.is_a?(Lrama::Lexer::Token::Tag) ? value.member : nil
      tokens << JSON.parse([token[0].to_s, value.s_value, strings_tags_site(value.location), member].to_json)
    end
  rescue error : Exception
    message = error.message
  end
  puts [entry["name"].as_s, tokens, message].to_json
end
fixture["parsed"].as_a.each do |entry|
  phase = "parse"
  message = nil
  grammar = nil
  begin
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("parsed.y", entry["text"].as_s))).parse
    # Observable in rescue; Ameba does not follow the exception path.
    # ameba:disable Lint/UselessAssign
    phase = "prepare"
    grammar.prepare
    grammar.validate!
    phase = "complete"
  rescue error : Exception
    message = error.message
  end
  rule = grammar.try(&.rules.last?)
  puts [entry["name"].as_s, phase, message, grammar.try { |value| value.terms.map { |sym| [sym.name, sym.alias_name, sym.tag.try(&.s_value)] } }, rule.try { |value| value.rhs!.map { |sym| [sym.name, sym.tag.try(&.s_value)] } }, rule.try(&.token_code).try { |code| strings_tags_references(code) }].to_json
end
fixture["references"].as_a.each_with_index do |entry, index|
  text = entry.as_s
  file = Lrama::Lexer::GrammarFile.new("action.y", text)
  location = Lrama::Lexer::Location.new(file, 1, 0, 1, text.size)
  code = Lrama::Lexer::Token::UserCode.new(text, location)
  first = code.references
  puts ["references", index, first.same?(code.references), strings_tags_references(code)].to_json
end
