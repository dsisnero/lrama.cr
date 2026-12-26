require "./parser"
require "json"

class WitnessParser < Parser
  getter first_error : Int32? = nil
  getter first_expected = [] of String
  getter unexpected : String? = nil

  def error_recovery? : Bool
    false
  end

  def lac? : Bool
    lookahead_correction?
  end

  def numbers : Hash(String, Int32)
    Hash(String, Int32).new.tap do |names|
      yyntokens.times { |symbol| names[token_name(symbol)] = symbol }
    end
  end

  protected def on_error(token : Lrama::Runtime::Token, expected_tokens : Array(String)?)
    @first_error = @state_stack.last?
    @first_expected = expected_tokens || [] of String
    @unexpected = token_name(token.sym)
  end
end

class WitnessLexer
  include Lrama::Runtime::Lexer
  getter reads = 0

  def initialize(@symbols : Array(Int32), @eof : Int32)
  end

  def next_token : Lrama::Runtime::Token
    symbol = @symbols[@reads]? || @eof
    @reads += 1
    Lrama::Runtime::Token.new(symbol)
  end
end

manifest = JSON.parse(File.read(ARGV[0]))
numbers = WitnessParser.new.numbers
raise "wrong LAC mode" unless WitnessParser.new.lac? == manifest["lac"].as_bool
checked = 0
manifest["entries"].as_a.each do |entry|
  expected = [] of String
  entry["inputs"].as_a.each do |input|
    symbols = input.as_a.map { |name| numbers[name.as_s] }
    parser = WitnessParser.new
    lexer = WitnessLexer.new(symbols, parser.eof_symbol)
    status = parser.parse(lexer)
    raise "accepted witness #{input}" unless status == 1
    raise "wrong error state #{input}" unless parser.first_error == entry["state"].as_i
    raise "wrong read cost #{input}" unless lexer.reads == symbols.size
    raise "wrong unexpected token #{input}" unless entry["unexpected"].as_a.map(&.as_s).includes?(parser.unexpected)
    expected.concat(parser.first_expected)
    checked += 1
  end
  raise "wrong expected union" unless expected.uniq.sort! == entry["expected"].as_a.map(&.as_s).sort!
end
# Positive controls exercise generated reductions and acceptance, not just errors.
[["A", "X"], ["B", "B", "X", "Y"]].each do |input|
  parser = WitnessParser.new
  status = parser.parse(WitnessLexer.new(input.map { |name| numbers[name] }, parser.eof_symbol))
  raise "rejected control #{input}" unless status == 0 && parser.first_error.nil?
end
puts "#{checked} generated witnesses replayed; two acceptance controls pass"
