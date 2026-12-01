# Current pinned upstream oracle; no network or generated manifests.
require_relative "../../lrama/lib/lrama"

class SpecializedAuditId < Lrama::Grammar::Symbol::Id
end

class SpecializedAuditType < Lrama::Grammar::Type
end

file = Lrama::Lexer::GrammarFile.new("identity.y", "term")
location = Lrama::Lexer::Location.new(grammar_file: file, first_line: 3, first_column: 0, last_line: 3, last_column: 4)
tokens = [Lrama::Lexer::Token::Ident.new(s_value: "term", location: location), Lrama::Lexer::Token::Char.new(s_value: "'t'", location: location), Lrama::Lexer::Token::Str.new(s_value: "\"term\"", location: location)]
ids = tokens.map { |token| Lrama::Grammar::Symbol::Id.from_token(token) }
puts "id.names=#{ids.map(&:name).inspect}"
puts "id.kinds=#{ids.map { |identity| identity.kind.to_s }.inspect}"
puts "id.ident=#{ids.map(&:ident?).inspect}"
puts "id.char=#{ids.map(&:char?).inspect}"
id = ids.first
same = Lrama::Grammar::Symbol::Id.new(name: "term", kind: :ident)
specialized = SpecializedAuditId.new(name: "term", kind: :ident)
puts "id.equal=#{[id == same, id == ids[1], id == specialized, specialized == id, specialized == SpecializedAuditId.new(name: "term", kind: :ident), id == nil, id == "term"].inspect}"
begin
  Lrama::Grammar::Symbol::Id.from_token(Lrama::Lexer::Token::Tag.new(s_value: "<i>", location: location))
rescue RuntimeError => error
  puts "id.invalid=#{error.message}"
end
tag = Lrama::Lexer::Token::Tag.new(s_value: "<i>", location: location)
value = Lrama::Grammar::Type.new(id: id, tag: tag)
empty = Lrama::Grammar::Type.new(id: id, tag: nil)
other_type = SpecializedAuditType.new(id: id, tag: tag)
puts "type.sharing=#{[value.id.equal?(id), value.tag.equal?(tag)].inspect}"
puts "type.equal=#{[value == Lrama::Grammar::Type.new(id: same, tag: tag), value == empty, empty == Lrama::Grammar::Type.new(id: same, tag: nil), value == other_type, other_type == value, other_type == SpecializedAuditType.new(id: id, tag: tag), value == nil, value == "term"].inspect}"
resolver = Lrama::Grammar::Symbols::Resolver.new
symbol = resolver.add_nterm(id: id)
puts "location.initial=#{resolver.nterm_location(symbol).inspect}"
resolver.add_nterm(id: same, location: location)
resolver.add_nterm(id: id, location: Lrama::Lexer::Location.new(grammar_file: file, first_line: 8, first_column: 0, last_line: 8, last_column: 4))
puts "location.first=#{resolver.nterm_location(symbol)&.first_line}"
puts "resolver.identity=#{resolver.find_symbol_by_id!(same).equal?(symbol)}"
resolver.fill_nterm_type([Lrama::Grammar::Type.new(id: same, tag: tag), empty])
puts "resolver.cleared_tag=#{symbol.tag.inspect}"
["type", "nterm"].each do |directive|
  text = "%#{directive} <i> expr\n%#{directive} expr\n%%\nexpr: ;\n%%\n"
  grammar = Lrama::Parser.new(text, "nullable.y").parse
  grammar.prepare
  puts "parser.#{directive}.types=#{grammar.types.map { |type| [type.id.name, type.tag&.s_value] }.inspect}"
  puts "parser.#{directive}.resolved_tag=#{grammar.find_symbol_by_s_value!("expr").tag.inspect}"
end
