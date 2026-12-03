require "json"
require_relative "../../lrama/lib/lrama"

def action_quoting_code(text)
  file = Lrama::Lexer::GrammarFile.new("action.y", text)
  Lrama::Lexer::Token::UserCode.new(s_value: text, location: Lrama::Lexer::Location.new(grammar_file: file, first_line: 1, first_column: 0, last_line: 1, last_column: text.size))
end

fixture = JSON.parse(File.read("spec/fixtures/action_reference_quoting/cases.json"))
group = "common"
fixture[group].each_with_index do |entry, index|
  text = entry["text"]
  code = action_quoting_code(text)
  refs = code.references
  lexemes = refs.map { |ref| text[ref.first_column...ref.last_column] }
  raise "Unexpected reference selection in #{group}/#{index}" unless lexemes == entry["lexemes"]
  raise "Reference cache changed" unless refs.equal?(code.references)
  fields = refs.map { |ref| [ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag&.s_value, ref.first_column, ref.last_column] }
  puts [group, index, fields, lexemes, refs.equal?(code.references)].to_json
end

if group == "common"
  text = "%union { int i; }\n%token <i> NUM\n%type <i> start\n%%\nstart: NUM { /* é🙂 */ $$ = $1; };\n"
  grammar = Lrama::Parser.new(text, "unicode.y").parse
  grammar.prepare
  rule = grammar.rules.last
  translated = rule.translated_code(grammar)
  puts ["multibyte_translation", translated].to_json
end

if group == "common"
  ["{ $1; }", "{ $1; { $2; } }"].each_with_index do |body, index|
    lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("nested.y", body + "};"))
    lexer.status = :c_declaration
    lexer.end_symbol = "}"
    token = lexer.next_token || raise("Missing action")
    site = token[1].location
    lexer.status = :initial
    following = [lexer.next_token[0].to_s, lexer.next_token[0].to_s]
    puts ["nested_body", index, token[1].s_value, [site.first_line, site.first_column, site.last_line, site.last_column], following].to_json
  end
end
