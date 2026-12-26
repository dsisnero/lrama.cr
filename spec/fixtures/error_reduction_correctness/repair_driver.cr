require "./parser"
require "json"

["a b c", "a c"].each do |input|
  parser = Parser.new
  status = parser.parse(ParserLexer.new(input))
  puts({input, status, parser.result, parser.diagnostics.map(&.message)}.to_json)
end
