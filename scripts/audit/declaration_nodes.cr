# Node order, spans and evaluated values from the current pinned declaration model.
require "../../src/lrama"

def declarations_parse(text, path = "declarations.y")
  Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new(path, text))).parse
end

def declaration_site(location)
  [location.first_line, location.first_column, location.last_line, location.last_column]
end

def declaration_text(value)
  value ? value.s_value : nil
end

def declaration_hook(value : Lrama::Lexer::Token::Base?)
  value.try(&.s_value)
end

grammar = declarations_parse(File.read("spec/fixtures/declarations/ordered.y"))
grammar.nodes.each do |node|
  puts "node=#{[node.class.name.split("::").last, declaration_site(node.location)].inspect}"
end
grammar.nodes.select(Lrama::Grammar::Node::TokenDecl).each do |node|
  puts "tokens=#{node.tokens.map { |token| [token.id.s_value, token.token_id, token.alias_name, declaration_text(token.tag), declaration_site(token.location)] }.inspect}"
end
grammar.nodes.select(Lrama::Grammar::Node::TypeDecl).each do |node|
  puts "types=#{node.symbols.map { |symbol| [symbol.id.s_value, declaration_text(symbol.tag)] }.inspect}"
end
grammar.nodes.select(Lrama::Grammar::Node::PrecedenceDecl).each do |node|
  puts "precedence.node=#{[node.type.to_s, node.number, node.tokens.map { |token| [token.id.s_value, declaration_text(token.tag)] }].inspect}"
end
puts "effects.flags=#{[grammar.required?, grammar.no_stdlib?, grammar.locations?, grammar.expect].inspect}"
puts "effects.define=#{grammar.define.map { |key, value| [key, value] }.inspect}"
puts "effects.params=#{[grammar.lex_params, grammar.parse_params].inspect}"
puts "effects.code=#{[grammar.aux.prologue, grammar.aux.prologue_first_lineno, grammar.aux.epilogue, grammar.aux.epilogue_first_lineno, declaration_text(grammar.initial_action)].inspect}"
puts "effects.hooks=#{[declaration_hook(grammar.after_shift), declaration_hook(grammar.before_reduce), declaration_hook(grammar.after_reduce), declaration_hook(grammar.after_shift_error_token), declaration_hook(grammar.after_pop_stack)].inspect}"
puts "effects.precedences=#{grammar.precedences.map { |precedence| [precedence.symbol.try(&.name), precedence.precedence, precedence.lineno] }.inspect}"
puts "effects.rules=#{grammar.parameterized_rules.map { |rule| [rule.name, rule.required_parameters_count, rule.inline?] }.inspect}"
puts "effects.builders=#{grammar.rule_builders.map { |builder| [builder.lhs.try(&.name), builder.lhs_alias_name, builder.rhs.size, !builder.action.nil?] }.inspect}"
puts "effects.code_counts=#{[grammar.printers.size, grammar.destructors.size, grammar.error_tokens.size, grammar.percent_codes.size].inspect}"
# Evaluation already happened in parse; normalization must not repeat it.
grammar.prepare
puts "prepared.counts=#{[grammar.types.size, grammar.rule_builders.size, grammar.precedences.size].inspect}"
["", "tail", "tail\n", "tail\n\n"].each_with_index do |ending, index|
  parsed = declarations_parse("%%\nexpr: ;\n%%" + ending)
  epilogue = parsed.nodes.select(Lrama::Grammar::Node::EpilogueDecl).first
  puts "epilogue.#{index}=#{[epilogue.code.s_value, declaration_site(epilogue.location)].inspect}"
end
[
  "", "%%\n", "%%\n%%\n", "%token NUM\n", "%%\n%token NUM\n",
  "%%\nexpr:\n", "%%\n%token NUM;\n",
  "%token NUM\n%nterm NUM\n%%\nexpr: NUM;\n",
  "%%\nexpr: 'é';\n",
].each_with_index do |text, index|
  parsed = declarations_parse(text)
  puts "syntax.#{index}=#{parsed.nodes.map(&.class.name.split("::").last).inspect}"
rescue error : Exception
  puts "syntax.#{index}=#{error.message.inspect}"
end
