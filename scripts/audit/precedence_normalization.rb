require "json"
require_relative "../../lrama/lib/lrama"

class Lrama::Grammar
  # Expose only the private normalization boundary to this audit executable.
  def audit_sort_precedence
    sort_precedence
  end
end

def normalization_snapshot(grammar)
  grammar.precedences.map { |prec| [prec.symbol&.name, prec.symbol&.number, prec.type&.to_s, prec.precedence, prec.lineno] }
end

def normalization_grammar(text)
  Lrama::Parser.new(text, "normalization.y").parse
end

if ARGV.include?("--collections")
  grammar = normalization_grammar("%left A\n%%\nstart: A;\n")
  collection = grammar.precedences
  grammar.prepare
  first = grammar.precedences.first
  symbol = first.symbol || raise("Expected symbol")
  first.precedence = 7
  rejected = false
  begin
    grammar.add_right(symbol, 8, 20)
  rescue FrozenError
    rejected = true
  end
  contract = [collection.equal?(grammar.precedences), collection.frozen?, rejected, first.precedence == 7, symbol.precedence.equal?(first)]
  raise "Source frozen collection contract changed" unless contract == [true, true, true, true, true]
  puts contract.to_json
  exit
end

[
  "%token B A\n%left A\n%right B",
  "%left <i> A <j> B\n%nonassoc C",
  "%token A B\n%right B\n%left A\n%nonassoc B",
  "%token A B\n%left B A\n%precedence A\n%right B",
  "%token B 300 A 400\n%left A B",
  "",
].each_with_index do |declarations, index|
  grammar = normalization_grammar(declarations + "\n%%\nstart: ;\n")
  collection = grammar.precedences
  puts ["parsed.before", index, normalization_snapshot(grammar)].to_json
  grammar.prepare
  puts ["parsed.after", index, collection.equal?(grammar.precedences), normalization_snapshot(grammar)].to_json
  begin
    grammar.send(:validate_duplicated_precedence!)
    puts ["duplicates", index, nil].to_json
  rescue => error
    puts ["duplicates", index, error.message].to_json
  end
end
[
  [7, 3, 5], [nil], [nil, nil], [nil, 3], [3, nil], [0, nil],
  [4, 4, 3], [5, 3, 5, 3], [],
].each_with_index do |numbers, index|
  grammar = Lrama::Grammar.new(Lrama::Grammar::Counter.new(0), Lrama::Grammar::Counter.new(0), false)
  numbers.each_with_index do |number, item|
    symbol = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "S#{item}", kind: :ident), term: true)
    symbol.number = number if number
    grammar.precedences << Lrama::Grammar::Precedence.new(type: :left, symbol: symbol, precedence: item, lineno: item + 1)
  end
  collection = grammar.precedences
  category = "sorted"
  begin
    result = grammar.audit_sort_precedence
    raise "Normalization replaced the canonical array" unless result.equal?(collection)
  rescue ArgumentError => error
    category = "incomparable"
    STDERR.puts "manual.#{index}: #{error.class}: #{error.message}"
  end
  puts ["manual", index, category, collection.equal?(grammar.precedences), normalization_snapshot(grammar)].to_json
end

grammar = normalization_grammar("%left A\n%%\nstart: A;\n")
collection = grammar.precedences
grammar.precedences << Lrama::Grammar::Precedence.new(type: nil, symbol: nil, precedence: nil, lineno: nil)
rejected = false
begin
  grammar.audit_sort_precedence
rescue => error
  rejected = true
  STDERR.puts "missing_symbol: #{error.class}: #{error.message}"
end
puts ["missing_symbol", rejected, collection.equal?(grammar.precedences), normalization_snapshot(grammar)].to_json

grammar = normalization_grammar("%left A\n%%\nstart: A;\n")
external = Lrama::Grammar::Symbol.new(id: Lrama::Grammar::Symbol::Id.new(name: "external", kind: :ident), term: true)
grammar.precedences << Lrama::Grammar::Precedence.new(type: :right, symbol: external, precedence: 1, lineno: 10)
rejected = false
begin
  grammar.prepare
rescue ArgumentError
  rejected = true
end
puts ["prepare_incomparable", rejected, normalization_snapshot(grammar)].to_json
