require "json"
require "../../src/lrama"

private def contract_token(name : String, text : String, location : Lrama::Lexer::Location) : Lrama::Lexer::Token::Base
  case name
  when "Base"     then Lrama::Lexer::Token::Base.new(text, location)
  when "Ident"    then Lrama::Lexer::Token::Ident.new(text, location)
  when "Tag"      then Lrama::Lexer::Token::Tag.new(text, location)
  when "Str"      then Lrama::Lexer::Token::Str.new(text, location)
  when "Char"     then Lrama::Lexer::Token::Char.new(text, location)
  when "Empty"    then Lrama::Lexer::Token::Empty.new(location)
  when "Token"    then Lrama::Lexer::Token::Token.new(text, location)
  when "UserCode" then Lrama::Lexer::Token::UserCode.new(text, location)
  else                 raise "Unknown token #{name}"
  end
end

fixtures = JSON.parse(File.read("spec/fixtures/lexer_tokens/cases.json"))
observations = [] of String
file = Lrama::Lexer::GrammarFile.new("token.y", "first\n  é中 name\nlast")
location = Lrama::Lexer::Location.new(file, 2, 2, 2, 6)
other = Lrama::Lexer::Location.new(file, 1, 0, 1, 1)
["Base", "Ident", "Tag", "Str", "Char", "Empty", "Token", "UserCode"].each do |name|
  fixtures["values"].as_a.each do |value|
    text = value.as_s
    token = contract_token(name, text, location)
    same = contract_token(name, text, other)
    token.referred = false
    before = {token.referred?, token.errors.dup}
    token.referred = true
    observations << {"token", name, text, token.s_value, token.to_s, "#{token}", token.loc.same?(location), {token.line, token.column, token.first_line, token.first_column, token.last_line, token.last_column}, before, {token.referred?, token.errors}, token == same, token == Lrama::Lexer::Token::Ident.new(token.text_value, location), token == nil}.to_json
  end
end
fixtures["tags"].as_a.each do |value|
  text = value.as_s
  token = Lrama::Lexer::Token::Tag.new(text, location)
  result = begin
    {"ok", token.member}
  rescue error
    {"error", error.message}
  end
  observations << {"tag", text, result}.to_json
end
fixtures["chars"].as_a.each do |value|
  text = value.as_s
  token = Lrama::Lexer::Token::Char.new(text, location)
  errors = token.errors
  errors << "existing"
  first = token.validate
  first_value = first.try(&.dup)
  second = token.validate
  observations << {"validate", text, first_value, second, token.errors, token.errors.same?(errors)}.to_json
end
base = Lrama::Lexer::Token::Base.new("name", location)
observations << {"base-validate", base.validate, base.errors}.to_json
code = Lrama::Lexer::Token::UserCode.new("plain", location)
tag = Lrama::Lexer::Token::Tag.new("<val>", location)
code.tag = tag
set = {code.tag.try(&.s_value), code.tag.same?(tag)}
code.tag = nil
observations << {"tag-metadata", set, code.tag.try(&.s_value)}.to_json
[{0, 2}, {3, 7}, {7, 8}].each do |left, right|
  token = Lrama::Lexer::Token::UserCode.new("é中\n name", Lrama::Lexer::Location.new(file, 2, 2, 3, 5))
  reference = Lrama::Grammar::Reference.new(type: :dollar, name: "bad", first_column: left, last_column: right)
  result = begin
    token.invalid_ref(reference, "invalid reference")
  rescue error
    error.message
  end
  observations << {"invalid-ref", left, right, result}.to_json
end

private def consumer(text : String)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("consumer.y", text))).parse
  grammar.prepare
  {"ok", grammar.terms.map { |term| {term.id.name, term.token_id} }}
rescue error
  {"error", error.message}
end

fixtures["grammars"].as_a.each_with_index do |value, index|
  observations << {"consumer", index, consumer(value.as_s)}.to_json
end
boundaries = fixtures["boundaries"].as_a.map_with_index { |value, index| {"integer-boundary", index, consumer(value.as_s)}.to_json }
raw_integer = Lrama::Lexer::Token::Int.new("0012", location)
metadata = Lrama::Lexer::Token::Base.new("name", location)
boundaries << {"native-domain", raw_integer.s_value, raw_integer.to_s, metadata.referred?}.to_json
if ARGV.includes?("--receipt")
  raise "Native token contracts changed" unless observations == File.read_lines("spec/fixtures/lexer_tokens/oracle.jsonl")
  raise "Native token boundaries changed" unless boundaries == File.read_lines("spec/fixtures/lexer_tokens/native-integer-reader-boundaries.jsonl")
  count = observations.size + boundaries.size
  puts({version: 1, tests: [{id: "tokens-native", collected: count, executed: count, passed: count, skipped: 0}]}.to_json)
elsif ARGV.includes?("--boundaries")
  boundaries.each { |observation| puts observation }
else
  observations.each { |observation| puts observation }
end
