require "json"
require "../../src/lrama"

def character_snapshot(symbol)
  [symbol.name, symbol.number, symbol.token_id]
end

def character_add(resolver, entry)
  id = Lrama::Grammar::Symbol::Id.new(name: entry["name"].as_s, kind: entry["kind"]?.try(&.as_s) == "char" ? :char : :ident)
  symbol = if entry["term"]?.try(&.as_bool) == false
             resolver.add_nterm(id)
           else
             resolver.add_term(id, token_id: entry["code"]?.try(&.as_i))
           end
  if number = entry["number"]?
    symbol.number = number.as_i
  end
  symbol.error_symbol = true if entry["error"]?.try(&.as_bool)
end

fixture = JSON.parse(File.read("spec/fixtures/characters/codes.json"))
fixture["parsed"].as_a.each do |entry|
  grammar = nil
  phase = "parse"
  message = nil
  begin
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("character.y", entry["text"].as_s))).parse
    # Observed in rescue if normalization raises; Ameba does not follow that path.
    # ameba:disable Lint/UselessAssign
    phase = "prepare"
    grammar.prepare
    phase = "complete"
  rescue error : Exception
    message = error.message
  end
  puts [entry["name"].as_s, phase, message, grammar.try { |value| value.symbols.map { |symbol| character_snapshot(symbol) } }].to_json
end
fixture["direct"].as_h.each do |name, entry|
  resolver = Lrama::Grammar::Symbols::Resolver.new
  entry["initial"].as_a.each { |symbol| character_add(resolver, symbol) }
  3.times do |pass|
    entry["append"]?.try(&.as_a.each { |symbol| character_add(resolver, symbol) }) if pass == 2
    message = nil
    begin
      resolver.fill_symbol_number
    rescue error : Exception
      message = error.message
    end
    puts [name, pass, message, resolver.symbols.map { |symbol| character_snapshot(symbol) }].to_json
  end
end
