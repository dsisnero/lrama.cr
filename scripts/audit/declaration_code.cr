require "json"
require "../../src/lrama"

alias DeclarationContractRecord = Lrama::Grammar::Printer | Lrama::Grammar::Destructor | Lrama::Grammar::ErrorToken

private def site(location : Lrama::Lexer::Location?)
  location.try { |value| {value.first_line, value.first_column, value.last_line, value.last_column} }
end

private def token(value : Lrama::Lexer::Token::Base)
  {value.class.name.split("::").last, value.s_value, site(value.location)}
end

private def record_value(value : DeclarationContractRecord)
  {value.class.name.split("::").last, value.ident_or_tags.map { |selector| token(selector) }, token(value.token_code), value.lineno}
end

private def parse(text : String)
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("declaration.y", text))).parse
end

private def root(grammar : Lrama::Grammar)
  {grammar.printers.map { |value| record_value(value) }, grammar.destructors.map { |value| record_value(value) }, grammar.error_tokens.map { |value| record_value(value) }}
end

private def identities(grammar : Lrama::Grammar)
  {grammar.printers.map(&.object_id), grammar.destructors.map(&.object_id), grammar.error_tokens.map(&.object_id)}
end

private def bound(value : DeclarationContractRecord?, records)
  value.try { |entry| {record_value(entry), records.index(&.same?(entry))} }
end

private def bindings(grammar : Lrama::Grammar)
  grammar.symbols.map do |symbol|
    {symbol.id.name, bound(symbol.printer, grammar.printers), bound(symbol.destructor, grammar.destructors), bound(symbol.error_token, grammar.error_tokens)}
  end
end

private def shared(records, nodes)
  records.zip(nodes).map { |value, node| {value.ident_or_tags.same?(node.ident_or_tags), value.token_code.same?(node.code), value.lineno == node.location.first_line} }
end

private def create(name : String, selectors, code, line) : DeclarationContractRecord
  case name
  when "Printer"    then Lrama::Grammar::Printer.new(selectors, code, line)
  when "Destructor" then Lrama::Grammar::Destructor.new(selectors, code, line)
  when "ErrorToken" then Lrama::Grammar::ErrorToken.new(selectors, code, line)
  else                   raise "Unknown declaration #{name}"
  end
end

private def translate(value : DeclarationContractRecord | Lrama::Grammar::Code, tag)
  result = value.is_a?(Lrama::Grammar::Code) ? value.translated_code : value.translated_code(tag)
  {"ok", result}
rescue error
  {"error", error.message}
end

fixtures = JSON.parse(File.read("spec/fixtures/declaration_code/cases.json"))
observations = [] of String
fixtures["grammars"].as_a.each do |entry|
  grammar = parse(entry["source"].as_s)
  before = root(grammar)
  stamp = identities(grammar)
  sharing = {shared(grammar.printers, grammar.nodes.select(Lrama::Grammar::Node::PrinterDecl)), shared(grammar.destructors, grammar.nodes.select(Lrama::Grammar::Node::DestructorDecl)), shared(grammar.error_tokens, grammar.nodes.select(Lrama::Grammar::Node::ErrorTokenDecl))}
  grammar.prepare
  observations << {"root", entry["name"].as_s, before, root(grammar), stamp == identities(grammar), sharing, bindings(grammar)}.to_json
end
location = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("manual.y", "plain();"), 1, 0, 1, 8)
selectors = [Lrama::Lexer::Token::Ident.new("A", location), Lrama::Lexer::Token::Tag.new("<value>", location)] of Lrama::Lexer::Token::Base
code = Lrama::Lexer::Token::UserCode.new("plain();", location)
["Printer", "Destructor", "ErrorToken"].each do |name|
  value = create(name, selectors, code, 99)
  before = record_value(value)
  selectors << selectors.first
  observations << {"record", name, before, record_value(value), value.ident_or_tags.same?(selectors), value.token_code.same?(code)}.to_json
  selectors.pop
end
grammar = parse(fixtures["grammars"][1]["source"].as_s)
{"printer" => grammar.add_printer(selectors, code, -2), "destructor" => grammar.add_destructor(selectors, code, -2), "error_token" => grammar.add_error_token(selectors, code, -2)}.each do |name, result|
  same = case name
         when "printer"    then result.same?(grammar.printers)
         when "destructor" then result.same?(grammar.destructors)
         else                   result.same?(grammar.error_tokens)
         end
  observations << {"append", name, same, record_value(result.last), result.last.ident_or_tags.same?(selectors), result.last.token_code.same?(code)}.to_json
end
printer = Lrama::Grammar::Printer.new(selectors, code, 1)
new_selectors = [Lrama::Lexer::Token::Ident.new("B", location)] of Lrama::Lexer::Token::Base
new_code = Lrama::Lexer::Token::UserCode.new("updated($$);", location)
returned = (printer.ident_or_tags = new_selectors)
observations << {"setter", "selectors", record_value(printer), returned.same?(new_selectors)}.to_json
returned_code = (printer.token_code = new_code)
observations << {"setter", "code", record_value(printer), returned_code.same?(new_code)}.to_json
returned_line = (printer.lineno = 42)
observations << {"setter", "line", record_value(printer), returned_line}.to_json
grammar = parse(fixtures["grammars"][1]["source"].as_s)
printer = grammar.printers.first
printer.ident_or_tags = new_selectors
printer.token_code = new_code
printer.lineno = 42
grammar.prepare
before = bindings(grammar)
printer.token_code = code
observations << {"mutated-binding", before, bindings(grammar), grammar.printers.first.same?(printer)}.to_json
fixtures["translations"].as_a.each do |entry|
  text = entry.as_s
  location = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("translation.y", text), 1, 0, text.count('\n') + 1, text.split('\n').last.size)
  raw = Lrama::Lexer::Token::UserCode.new(text, location)
  ["Printer", "Destructor", "ErrorToken"].each do |name|
    kind = {"Printer" => :printer, "Destructor" => :destructor, "ErrorToken" => :error_token}[name]
    value = create(name, selectors, raw, 5)
    tag = Lrama::Lexer::Token::Tag.new("<value.member>", location)
    wrapper = name == "Destructor" ? Lrama::Grammar::Code::DestructorCode.new(kind, raw, tag) : Lrama::Grammar::Code::PrinterCode.new(kind, raw, tag)
    refs = wrapper.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value), ref.first_column, ref.last_column} }
    observations << {"translation", name, text, record_value(value), {wrapper.class.name.split("::").last, wrapper.type.to_s, wrapper.s_value, wrapper.line, wrapper.column, wrapper.token_code.same?(raw), wrapper.references.same?(raw.references), refs}, translate(value, tag), translate(wrapper, tag)}.to_json
  end
end
grammar = parse(fixtures["grammars"][1]["source"].as_s)
printers = [Lrama::Grammar::Printer.new(new_selectors, code, 20)]
errors = [Lrama::Grammar::ErrorToken.new(new_selectors, code, 21)]
grammar.printers = printers
grammar.error_tokens = errors
grammar.prepare
observations << {"replace-arrays", grammar.printers.same?(printers), grammar.error_tokens.same?(errors), root(grammar), bindings(grammar)}.to_json
if ARGV.includes?("--receipt")
  raise "Native declaration contracts changed" unless observations == File.read_lines("spec/fixtures/declaration_code/oracle.jsonl")
  puts({version: 1, tests: [{id: "declarations-native", collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
