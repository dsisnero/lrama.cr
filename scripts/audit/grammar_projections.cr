require "json"
require "../../src/lrama"

def token_value(token : Lrama::Lexer::Token::Base?)
  return unless token
  loc = token.location || raise "Missing token location"
  {token.class.name.split("::").last, token.s_value, {loc.first_line, loc.first_column, loc.last_line, loc.last_column}}
end

def translated(code : Lrama::Grammar::Code)
  {"ok", code.translated_code}
rescue error
  {"error", error.message}
end

def code_value(code : Lrama::Grammar::Code?)
  return unless code
  references = code.references.map { |ref| {ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag.try(&.s_value), ref.first_column, ref.last_column} }
  {code.class.name.split("::").last, code.type.to_s, token_value(code.token_code), code.s_value, code.line, code.column, references, code.references.same?(code.token_code.references), translated(code)}
end

def hooks(grammar : Lrama::Grammar)
  [{"after_shift", grammar.after_shift, grammar.nodes.select(Lrama::Grammar::Node::AfterShiftDecl).last?.try(&.id)},
   {"before_reduce", grammar.before_reduce, grammar.nodes.select(Lrama::Grammar::Node::BeforeReduceDecl).last?.try(&.id)},
   {"after_reduce", grammar.after_reduce, grammar.nodes.select(Lrama::Grammar::Node::AfterReduceDecl).last?.try(&.id)},
   {"after_shift_error_token", grammar.after_shift_error_token, grammar.nodes.select(Lrama::Grammar::Node::AfterShiftErrorTokenDecl).last?.try(&.id)},
   {"after_pop_stack", grammar.after_pop_stack, grammar.nodes.select(Lrama::Grammar::Node::AfterPopStackDecl).last?.try(&.id)}]
end

def root_value(grammar : Lrama::Grammar)
  hook_values = hooks(grammar).map { |name, token, node_token| {name, token_value(token), token.same?(node_token)} }
  action_node = grammar.nodes.select(Lrama::Grammar::Node::InitialActionDecl).last?
  union_node = grammar.nodes.select(Lrama::Grammar::Node::UnionDecl).last?
  union = grammar.union
  {hook_values, code_value(grammar.initial_action), grammar.initial_action.try(&.token_code).same?(action_node.try(&.code)),
   union.try { |value| {value.lineno, value.braces_less_code, code_value(value.code), value.code.token_code.same?(union_node.try(&.code))} },
   grammar.percent_codes.map { |code| {code.name, code.code} }}
end

def identities(grammar : Lrama::Grammar)
  hooks(grammar).map { |_, token, _| token.try(&.object_id) } + [grammar.initial_action.try(&.object_id), grammar.union.try(&.object_id), grammar.union.try(&.code.object_id)]
end

def wrapper(name : String, type : Symbol, token : Lrama::Lexer::Token::UserCode) : Lrama::Grammar::Code
  case name
  when "Code"              then Lrama::Grammar::Code.new(type, token)
  when "NoReferenceCode"   then Lrama::Grammar::Code::NoReferenceCode.new(type, token)
  when "InitialActionCode" then Lrama::Grammar::Code::InitialActionCode.new(type, token)
  else                          raise "Unknown wrapper"
  end
end

observations = [] of String
JSON.parse(File.read("spec/fixtures/grammar_projections/cases.json")).as_a.each do |entry|
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("projections.y", entry["source"].as_s))).parse
  before = root_value(grammar)
  stamp = identities(grammar)
  grammar.prepare
  observations << {"root", entry["name"].as_s, before, root_value(grammar), stamp == identities(grammar)}.to_json
end
grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("manual.y", "%%\nstart: %empty;\n"))).parse
file = Lrama::Lexer::GrammarFile.new("manual.y", "handler\n  payload;")
ident = Lrama::Lexer::Token::Ident.new("handler", Lrama::Lexer::Location.new(file, 1, 0, 1, 7))
token = Lrama::Lexer::Token::UserCode.new("payload;", Lrama::Lexer::Location.new(file, 2, 2, 2, 10))
grammar.after_shift = ident
grammar.before_reduce = ident
grammar.after_reduce = ident
grammar.after_shift_error_token = ident
grammar.after_pop_stack = ident
grammar.initial_action = Lrama::Grammar::Code::InitialActionCode.new(:initial_action, token)
code = Lrama::Grammar::Code::NoReferenceCode.new(:union, token)
result = grammar.set_union(code, 99)
percent_codes = grammar.add_percent_code(ident, token)
observations << {"manual", root_value(grammar), result.same?(grammar.union), result.code.same?(code), percent_codes.same?(grammar.percent_codes)}.to_json
grammar.after_shift = nil
grammar.before_reduce = nil
grammar.after_reduce = nil
grammar.after_shift_error_token = nil
grammar.after_pop_stack = nil
grammar.initial_action = nil
grammar.percent_codes.clear
observations << {"cleared", root_value(grammar)}.to_json
["Code", "NoReferenceCode", "InitialActionCode"].each do |name|
  first = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("first.y", "abc"), 1, 0, 1, 3)
  other = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("other.y", "abc"), 1, 1, 1, 3)
  left = wrapper(name, :union, Lrama::Lexer::Token::UserCode.new("abc", first))
  same = wrapper(name, :union, Lrama::Lexer::Token::UserCode.new("abc", other))
  observations << {"equality", name, left == same, left == wrapper(name, :param, same.token_code), left == wrapper(name, :union, Lrama::Lexer::Token::UserCode.new("different", other)), left == Lrama::Grammar::Code.new(:union, same.token_code), left == nil}.to_json
end
["plain", "$$", "@$", "$:$", "$1", "@1", "$:1", "$foo", "@foo", "$:foo"].each do |text|
  location = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("code.y", text), 1, 0, 1, text.size)
  token = Lrama::Lexer::Token::UserCode.new(text, location)
  observations << {"translation", text, code_value(Lrama::Grammar::Code::NoReferenceCode.new(:union, token)), code_value(Lrama::Grammar::Code::InitialActionCode.new(:initial_action, token))}.to_json
end
if ARGV.includes?("--receipt")
  raise "Native grammar projections changed" unless observations == File.read_lines("spec/fixtures/grammar_projections/oracle.jsonl")
  puts({version: 1, tests: [{id: "projections-native", collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
