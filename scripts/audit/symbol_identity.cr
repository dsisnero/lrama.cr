# Current Symbol::Id/Type oracle counterpart; no network or generated manifests.
require "../../src/lrama"

class SpecializedAuditId < Lrama::Grammar::Symbol::Id
end

class SpecializedAuditType < Lrama::Grammar::Type
end

file = Lrama::Lexer::GrammarFile.new("identity.y", "term")
location = Lrama::Lexer::Location.new(file, 3, 0, 3, 4)
tokens = [Lrama::Lexer::Token::Ident.new("term", location), Lrama::Lexer::Token::Char.new("'t'", location), Lrama::Lexer::Token::Str.new("\"term\"", location)]
ids = tokens.map { |token| Lrama::Grammar::Symbol::Id.from_token(token) }
puts "id.names=#{ids.map(&.name).inspect}"
puts "id.kinds=#{ids.map(&.kind.to_s).inspect}"
puts "id.ident=#{ids.map(&.ident?).inspect}"
puts "id.char=#{ids.map(&.char?).inspect}"
id = ids.first
same = Lrama::Grammar::Symbol::Id.new(name: "term", kind: :ident)
specialized = SpecializedAuditId.new(name: "term", kind: :ident)
puts "id.equal=#{[id == same, id == ids[1], id == specialized, specialized == id, specialized == SpecializedAuditId.new(name: "term", kind: :ident), id == nil, id == "term"].inspect}"
begin
  Lrama::Grammar::Symbol::Id.from_token(Lrama::Lexer::Token::Tag.new("<i>", location))
rescue error : Exception
  puts "id.invalid=#{error.message}"
end
tag = Lrama::Lexer::Token::Tag.new("<i>", location)
value = Lrama::Grammar::Type.new(id: id, tag: tag)
empty = Lrama::Grammar::Type.new(id: id, tag: nil)
other_type = SpecializedAuditType.new(id: id, tag: tag)
puts "type.sharing=#{[value.id.same?(id), value.tag.try(&.same?(tag))].inspect}"
puts "type.equal=#{[value == Lrama::Grammar::Type.new(id: same, tag: tag), value == empty, empty == Lrama::Grammar::Type.new(id: same, tag: nil), value == other_type, other_type == value, other_type == SpecializedAuditType.new(id: id, tag: tag), value == nil, value == "term"].inspect}"
resolver = Lrama::Grammar::Symbols::Resolver.new
symbol = resolver.add_nterm(id)
puts "location.initial=#{resolver.nterm_location(symbol).inspect}"
resolver.add_nterm(same, location: location)
resolver.add_nterm(id, location: Lrama::Lexer::Location.new(file, 8, 0, 8, 4))
puts "location.first=#{resolver.nterm_location(symbol).try(&.first_line)}"
puts "resolver.identity=#{resolver.find_symbol_by_id!(same).same?(symbol)}"
resolver.fill_nterm_type([Lrama::Grammar::Type.new(id: same, tag: tag), empty])
puts "resolver.cleared_tag=#{symbol.tag.inspect}"
["type", "nterm"].each do |directive|
  text = "%#{directive} <i> expr\n%#{directive} expr\n%%\nexpr: ;\n%%\n"
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("nullable.y", text))).parse
  grammar.prepare
  puts "parser.#{directive}.types=#{grammar.types.map { |type| [type.id.name, type.tag.try(&.s_value)] }.inspect}"
  puts "parser.#{directive}.resolved_tag=#{grammar.find_symbol_by_s_value!("expr").tag.inspect}"
end
