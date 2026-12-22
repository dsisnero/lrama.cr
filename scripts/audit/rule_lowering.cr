# Paired raw Id/location lowering contracts against the pinned reference.
require "../../src/lrama"

def lowering_parse(text)
  file = Lrama::Lexer::GrammarFile.new("lowering_probe.y", text)
  Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
end

def lowering_site(location)
  location ? [location.first_line, location.first_column, location.last_line, location.last_column] : nil
end

def lowering_signature(rule)
  lhs = rule._lhs
  locations = rule._rhs_locations
  [lhs ? lhs.name : nil, rule._rhs!.map { |id| [id.name, id.kind.to_s] }, lowering_site(rule._lhs_location), locations ? locations.map { |location| lowering_site(location) } : nil, rule.lineno]
end

def lowering_parent(grammar)
  grammar.rules.find do |rule|
    symbol = rule.lhs
    symbol && symbol.name == "expr"
  end || raise("Expected expr")
end

grammar = lowering_parse("%token NUM\n%%\nexpr[result]: NUM[item] { $result = $item; };\n%%\n")
builder = grammar.rule_builders.first
lhs = builder.lhs || raise("Expected LHS")
puts "builder.lhs=#{[lhs.name, builder.lhs_alias_name, lowering_site(builder.lhs_location)].inspect}"
grammar.prepare
parent = lowering_parent(grammar)
puts "rule.raw=#{lowering_signature(parent).inspect}"
puts "rule.lhs_shared=#{parent._lhs.same?(builder.lhs)}"
symbol = parent.lhs || raise("Expected symbol")
puts "rule.global_alias=#{symbol.alias_name.inspect}"
code = parent.token_code || raise("Expected code")
puts "rule.references=#{code.references.map { |ref| [ref.name, ref.number] }.inspect}"

implicit = lowering_parse("%token NUM\n%%\nexpr:\n NUM;\n%%\n")
implicit.prepare
puts "accept.implicit=#{lowering_signature(implicit.rules.first).inspect}"
explicit = lowering_parse("%start expr\n%token NUM\n%%\nother: NUM;\nexpr: NUM;\n%%\n")
explicit.prepare
puts "accept.explicit=#{lowering_signature(explicit.rules.first).inspect}"
empty = lowering_parse("%%\nexpr: ;\n%%\n")
empty.prepare
puts "accept.empty=#{lowering_signature(empty.rules.first).inspect}"

cached = lowering_parse("%token NUM\n%rule pair(X): X;\n%%\nexpr: pair(NUM) pair(NUM);\n%%\n")
cached.prepare
parent = lowering_parent(cached)
puts "cache.parent=#{lowering_signature(parent).inspect}"
puts "cache.shared=#{[parent._rhs!.first.same?(parent._rhs!.last), cached.parameterized_resolver.created_lhs_list.first.same?(parent._rhs!.first)].inspect}"
child = cached.rules.find { |rule| rule._lhs.try(&.name) == "pair_NUM" } || raise("Expected expansion")
puts "cache.child=#{lowering_signature(child).inspect}"

midrule = lowering_parse("%token NUM\n%%\nexpr: NUM { $1 }[mid] NUM { $mid };\n%%\n")
midrule.prepare
puts "midrule.parent=#{lowering_signature(lowering_parent(midrule)).inspect}"
derived = midrule.rules.find { |rule| !rule.position_in_original_rule_rhs.nil? } || raise("Expected midrule")
puts "midrule.child=#{lowering_signature(derived).inspect}"

literal = lowering_parse("%%\nexpr: '+' '+';\n%%\n")
literal.prepare
parent = lowering_parent(literal)
puts "literal.raw=#{lowering_signature(parent).inspect}"
puts "literal.identity=#{[parent._rhs!.first == parent._rhs!.last, parent._rhs!.first.same?(parent._rhs!.last)].inspect}"

inline = lowering_parse("%rule %inline one: 'a' | 'b';\n%%\nexpr[result]: one { $result = 1; };\n%%\n")
inline.prepare
inline.rules.each do |rule|
  symbol = rule.lhs
  next unless symbol && symbol.name == "expr"
  code = rule.token_code || raise("Expected inline action")
  puts "inline.rule=#{[lowering_signature(rule), code.references.first.name, symbol.alias_name].inspect}"
end

[
  "%%\nexpr: MISSING;\n%%\n",
  "%start MISSING\n%%\nexpr: ;\n%%\n",
  "%start expr\n%start other\n%%\nexpr: ;\nother: ;\n%%\n",
].each_with_index do |text, index|
  lowering_parse(text).prepare
  puts "error.#{index}=accepted"
rescue error : Exception
  puts "error.#{index}=#{error.message.inspect}"
end

begin
  Lrama::Grammar.new.add_accept_rule
  puts "accept.no_rules=accepted"
rescue error : Exception
  puts "accept.no_rules=#{error.message.inspect}"
end
