# Paired current-baseline action contracts; helper adapters isolate the old Rule boundary.
require "../../src/lrama"

def contract_location(line = 1)
  file = Lrama::Lexer::GrammarFile.new("actions.y", "$X")
  Lrama::Lexer::Location.new(grammar_file: file, first_line: line, first_column: 0, last_line: line, last_column: 2)
end

def contract_symbol(name, location, alias_name = nil)
  token = Lrama::Lexer::Token::Ident.new(s_value: name, location: location)
  Lrama::Grammar::Node::RuleRhs::Symbol.new(token: token, alias_name: alias_name, location: location)
end

def contract_parse(text)
  file = Lrama::Lexer::GrammarFile.new("parsed.y", text)
  Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
end

def contract_lhs(builder, location)
  builder.lhs = Lrama::Lexer::Token::Ident.new(s_value: "expr", location: location)
end

location = contract_location
wrapper_location = contract_location(3)
parameter = Lrama::Lexer::Token::Ident.new(s_value: "X", location: location)
argument = contract_symbol("NUM", contract_location(5), "actual")
occurrence = contract_symbol("X", location, "use")
binding = Lrama::Grammar::Binding.new([parameter] of Lrama::Lexer::Token::Base, [argument] of Lrama::Grammar::Node::RuleRhs::Value)
resolved_symbol = binding.resolve_symbol(occurrence)
puts "symbol.aliases=#{[occurrence.alias_name, resolved_symbol.alias_name, argument.alias_name].inspect}"
puts "symbol.locations=#{[occurrence.location.first_line, resolved_symbol.location.first_line].inspect}"
puts "symbol.token_shared=#{resolved_symbol.as(Lrama::Grammar::Node::RuleRhs::Symbol).token.same?(argument.token)}"
tag = Lrama::Lexer::Token::Tag.new(s_value: "<i>", location: location)
args = [occurrence] of Lrama::Grammar::Node::RuleRhs::Value
call = Lrama::Grammar::Node::RuleRhs::InstantiateRule.new(name: "outer", args: args, alias_name: "call", lhs_tag: tag, location: wrapper_location)
resolved_call = binding.resolve_symbol(call).as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
puts "call.metadata=#{[resolved_call.name, resolved_call.alias_name, resolved_call.lhs_tag == tag, resolved_call.location.first_line].inspect}"
puts "call.args=#{resolved_call.args.map(&.name).inspect}"
puts "call.generated_name=#{binding.concatenated_args_str(call)}"
missing = Lrama::Grammar::Binding.new([parameter] of Lrama::Lexer::Token::Base, [] of Lrama::Grammar::Node::RuleRhs::Value)
puts "binding.unbound_shared=#{missing.resolve_symbol(occurrence).same?(occurrence)}"
rhs = Lrama::Grammar::Parameterized::Rhs.new
puts "action.absent=#{rhs.resolve_action(binding).inspect}"
rhs.symbols << occurrence
code = Lrama::Lexer::Token::UserCode.new(s_value: "$X + $other + $1", location: location)
retained = code.references.first
template = Lrama::Grammar::Node::RuleRhs::Action.new(code: code, alias_name: "result", tag: tag, location: wrapper_location)
rhs.action = template
resolved = rhs.resolve_action(binding) || raise "Expected action"
puts "action.fresh=#{[!resolved.same?(template), !resolved.code.same?(code)].inspect}"
puts "action.code=#{resolved.code.s_value}"
puts "action.references=#{resolved.code.references.map(&.name).inspect}"
puts "action.numeric=#{resolved.code.references.last.number}"
puts "action.metadata=#{[resolved.alias_name, resolved.tag == tag, resolved.location.first_line, resolved.code.location.first_line].inspect}"
puts "action.template=#{[retained.name, rhs.action.same?(template)].inspect}"
empty = Lrama::Grammar::Node::RuleRhs::Empty.new(location: location)
prec = Lrama::Grammar::Node::RuleRhs::Prec.new(token: parameter, location: wrapper_location)
puts "nodes.location_alias=#{[empty.loc.same?(location), prec.loc.same?(wrapper_location), prec.token.same?(parameter)].inspect}"

inline_rhs = Lrama::Grammar::Parameterized::Rhs.new
inline_rhs.symbols.concat([contract_symbol("a", location), contract_symbol("b", location)])
inline_rhs.action = Lrama::Grammar::Node::RuleRhs::Action.new(code: Lrama::Lexer::Token::UserCode.new(s_value: "VALUE", location: location), location: location)
resolver = Lrama::Grammar::Parameterized::Resolver.new
resolver.add_rule(Lrama::Grammar::Parameterized::Rule.new("inline_one", [] of Lrama::Lexer::Token::Base, [inline_rhs], inline: true))
builder = Lrama::Grammar::RuleBuilder.new(Lrama::Grammar::Counter.new(0), Lrama::Grammar::Counter.new(1), resolver)
contract_lhs(builder, location)
builder.add_rhs(contract_symbol("inline_one", location))
9.times { |index| builder.add_rhs(contract_symbol("t#{index}", location)) }
inline_code = Lrama::Lexer::Token::UserCode.new(s_value: "$1 + $10 + @1 + @10 + $<i>1", location: location)
builder.add_rhs(Lrama::Grammar::Node::RuleRhs::Action.new(code: inline_code, alias_name: "result", tag: tag, location: wrapper_location))
builder.complete_input
expanded = Lrama::Grammar::Inline::Resolver.new(builder).resolve.first.action || raise "Expected action"
puts "inline.code=#{expanded.code.s_value}"
puts "inline.metadata=#{[expanded.alias_name, expanded.tag == tag, expanded.location.first_line, expanded.code.location.first_line].inspect}"
puts "inline.original=#{inline_code.s_value}"

grammar = contract_parse("%token NUM\n%%\nexpr: NUM { $1 }[mid]<i> NUM { $mid };\n%%\n")
mid_action = grammar.rule_builders.first.rhs[1].as(Lrama::Grammar::Node::RuleRhs::Action)
puts "parser.action=#{[mid_action.alias_name, mid_action.tag.try(&.s_value)].inspect}"
grammar.prepare
derived = grammar.rules.find { |rule| rule.position_in_original_rule_rhs == 1 } || raise "Expected midrule"
puts "parser.midrule=#{[derived.lhs.try(&.name), derived.lhs_tag.try(&.s_value)].inspect}"
puts "parser.referred=#{mid_action.code.referred?}"

located = contract_parse("%token NUM\n%rule pair(X): X;\n%rule wrap(X): pair(X)[nested]<i>;\n%%\nexpr: pair(pair(NUM+))[result]<i>;\n%%\n")
root = located.rule_builders.first.rhs.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
nested = root.args.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
suffixed = nested.args.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
puts "parser.call_locations=#{[root.location.first_column, root.location.last_column, nested.location.first_column, nested.location.last_column, suffixed.location.first_column, suffixed.location.last_column].inspect}"
parameterized = located.parameterized_rules.last.rhs.first.symbols.first.as(Lrama::Grammar::Node::RuleRhs::InstantiateRule)
puts "parser.call_aliases=#{[root.alias_name, root.lhs_tag.try(&.s_value), parameterized.alias_name, parameterized.lhs_tag.try(&.s_value)].inspect}"

empty_grammar = contract_parse("%%\nexpr: %empty { 1 };\n%%\n")
empty_grammar.prepare
empty_rule = empty_grammar.rules.find do |entry|
  symbol = entry.lhs
  symbol && symbol.name == "expr"
end
raise("Expected empty rule") unless empty_rule
empty_code = empty_rule.token_code
puts "parser.empty_action=#{[empty_rule.empty_rule?, empty_code ? empty_code.s_value.strip : nil].inspect}"

["NUM %prec P { $1 }", "NUM { $1 } %prec P"].each_with_index do |rhs_text, index|
  precedence_grammar = contract_parse("%token NUM\n%precedence P\n%%\nexpr: #{rhs_text};\n%%\n")
  precedence_grammar.prepare
  parent = precedence_grammar.rules.find do |entry|
    symbol = entry.lhs
    symbol && symbol.name == "expr"
  end
  raise("Expected parent") unless parent
  parent_code = parent.token_code
  midrules = precedence_grammar.rules.count { |entry| !entry.position_in_original_rule_rhs.nil? }
  puts "parser.precedence_#{index}=#{[parent_code ? parent_code.s_value.strip : nil, midrules].inspect}"
end
