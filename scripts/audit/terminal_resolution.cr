# Exact paired snapshots: identity reuse, metadata, caches, diagnostics and failure state.
require "json"
require "../../src/lrama"

def terminal_snapshot(symbol)
  [symbol.name, symbol.id.kind.to_s, symbol.alias_name, symbol.tag.try(&.s_value), symbol.token_id]
end

fixture = JSON.parse(File.read("spec/fixtures/terminals/resolution.json"))
fixture["direct"].as_h.each do |name, entries|
  resolver = Lrama::Grammar::Symbols::Resolver.new
  steps = entries.as_a
  file = Lrama::Lexer::GrammarFile.new("direct.y", steps.map(&.["name"].as_s).join("\n"))
  references = [] of Lrama::Grammar::Symbol
  steps.each_with_index do |step, index|
    id = Lrama::Grammar::Symbol::Id.new(name: step["name"].as_s, kind: step["kind"]?.try(&.as_s) == "string" ? :string : :ident)
    site = Lrama::Lexer::Location.new(file, index + 1, 0, index + 1, id.name.size)
    tag = step["tag"]?.try { |value| Lrama::Lexer::Token::Tag.new(value.as_s, site) }
    # Populate the cached aggregate before every mutation, including failed ones.
    resolver.symbols
    error_message = nil
    reuse = nil
    begin
      result = resolver.add_term(id, step["alias"]?.try(&.as_s), tag, step["code"]?.try(&.as_i), step["replace"]?.try(&.as_bool) || false, location: step["site"]?.try(&.as_bool) == false ? nil : site)
      reuse = references.index(&.same?(result))
      references << result
    rescue error : Exception
      error_message = error.message
    end
    puts [name, index, error_message, reuse, resolver.terms.map { |symbol| terminal_snapshot(symbol) }, resolver.symbols.map(&.name), references.map(&.name)].to_json
  end
end
fixture["parsed"].as_a.each_with_index do |declarations, index|
  text = declarations.as_s + "\n%%\nstart: ;\n"
  begin
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("parsed.y", text))).parse
    puts ["parsed", index, grammar.terms.map { |symbol| terminal_snapshot(symbol) }].to_json
  rescue error : Exception
    puts ["parsed", index, error.message].to_json
  end
end
