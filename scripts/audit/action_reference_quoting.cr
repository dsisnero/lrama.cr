require "json"
require "../../src/lrama"

def action_quoting_code(text)
  file = Lrama::Lexer::GrammarFile.new("action.y", text)
  Lrama::Lexer::Token::UserCode.new(text, Lrama::Lexer::Location.new(file, 1, 0, 1, text.size))
end

fixture = JSON.parse(File.read("spec/fixtures/action_reference_quoting/cases.json"))
group = ARGV.includes?("--native") ? "native" : "common"
fixture[group].as_a.each_with_index do |entry, index|
  text = entry["text"].as_s
  code = action_quoting_code(text)
  refs = code.references
  lexemes = refs.map { |ref| text[ref.first_column...ref.last_column] }
  raise "Unexpected reference selection in #{group}/#{index}" unless lexemes == entry["lexemes"].as_a.map(&.as_s)
  raise "Reference cache changed" unless refs.same?(code.references)
  fields = refs.map { |ref| [ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value), ref.first_column, ref.last_column] }
  puts [group, index, fields, lexemes, refs.same?(code.references)].to_json
end

if group == "common"
  text = "%union { int i; }\n%token <i> NUM\n%type <i> start\n%%\nstart: NUM { /* é🙂 */ $$ = $1; };\n"
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("unicode.y", text))).parse
  grammar.prepare
  rule = grammar.rules.last
  code = rule.token_code || raise "Missing action"
  translated = Lrama::Grammar::Code::RuleAction.new(:rule_action, code, rule).translated_code
  puts ["multibyte_translation", translated].to_json
end

if group == "common"
  ["{ $1; }", "{ $1; { $2; } }"].each_with_index do |body, index|
    lexer = Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("nested.y", body + "};"))
    lexer.status = :c_declaration
    lexer.end_symbol = "}"
    token = lexer.next_token || raise "Missing action"
    site = token[1].location!
    lexer.status = :initial
    closing = lexer.next_token || raise "Missing delimiter"
    separator = lexer.next_token || raise "Missing separator"
    following = [closing[0].to_s, separator[0].to_s]
    puts ["nested_body", index, token[1].s_value, [site.first_line, site.first_column, site.last_line, site.last_column], following].to_json
  end
end
