# Exact paired snapshots: identity reuse, metadata, caches, diagnostics and failure state.
require "json"
require_relative "../../lrama/lib/lrama"

def terminal_snapshot(symbol)
  [symbol.name, symbol.id.kind.to_s, symbol.alias_name, symbol.tag&.s_value, symbol.token_id]
end

fixture = JSON.parse(File.read("spec/fixtures/terminals/resolution.json"))
fixture["direct"].each do |name, entries|
  resolver = Lrama::Grammar::Symbols::Resolver.new
  steps = entries
  file = Lrama::Lexer::GrammarFile.new("direct.y", steps.map { |step| step["name"] }.join("\n"))
  references = []
  steps.each_with_index do |step, index|
    id = Lrama::Grammar::Symbol::Id.new(name: step["name"], kind: (step["kind"] || "ident").to_sym)
    site = Lrama::Lexer::Location.new(grammar_file: file, first_line: index + 1, first_column: 0, last_line: index + 1, last_column: id.name.size)
    tag = step["tag"] && Lrama::Lexer::Token::Tag.new(s_value: step["tag"], location: site)
    # Populate the cached aggregate before every mutation, including failed ones.
    resolver.symbols
    error_message = nil
    reuse = nil
    begin
      result = resolver.add_term(id: id, alias_name: step["alias"], tag: tag, token_id: step["code"], replace: step["replace"] || false, location: step["site"] == false ? nil : site)
      reuse = references.index { |previous| previous.equal?(result) }
      references << result
    rescue => error
      error_message = error.message
    end
    puts [name, index, error_message, reuse, resolver.terms.map { |symbol| terminal_snapshot(symbol) }, resolver.symbols.map(&:name), references.map(&:name)].to_json
  end
end
fixture["parsed"].each_with_index do |declarations, index|
  text = declarations + "\n%%\nstart: ;\n"
  begin
    grammar = Lrama::Parser.new(text, "parsed.y").parse
    puts ["parsed", index, grammar.terms.map { |symbol| terminal_snapshot(symbol) }].to_json
  rescue => error
    puts ["parsed", index, error.message].to_json
  end
end
