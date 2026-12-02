require "json"
require_relative "../../lrama/lib/lrama"

def character_snapshot(symbol)
  [symbol.name, symbol.number, symbol.token_id]
end

def character_add(resolver, entry)
  id = Lrama::Grammar::Symbol::Id.new(name: entry["name"], kind: entry["kind"] == "char" ? :char : :ident)
  symbol = if entry["term"] == false
             resolver.add_nterm(id: id)
           else
             resolver.add_term(id: id, token_id: entry["code"])
           end
  symbol.number = entry["number"] if entry["number"]
  symbol.error_symbol = true if entry["error"]
end

fixture = JSON.parse(File.read("spec/fixtures/characters/codes.json"))
fixture["parsed"].each do |entry|
  grammar = nil
  phase = "parse"
  message = nil
  begin
    grammar = Lrama::Parser.new(entry["text"], "character.y").parse
    phase = "prepare"
    grammar.prepare
    phase = "complete"
  rescue => error
    message = error.message
  end
  puts [entry["name"], phase, message, grammar&.symbols&.map { |symbol| character_snapshot(symbol) }].to_json
end
fixture["direct"].each do |name, entry|
  resolver = Lrama::Grammar::Symbols::Resolver.new
  entry["initial"].each { |symbol| character_add(resolver, symbol) }
  3.times do |pass|
    entry["append"]&.each { |symbol| character_add(resolver, symbol) } if pass == 2
    message = nil
    begin
      resolver.fill_symbol_number
    rescue => error
      message = error.message
    end
    puts [name, pass, message, resolver.symbols.map { |symbol| character_snapshot(symbol) }].to_json
  end
end
