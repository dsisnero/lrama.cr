require "./parser"
require "json"

parser = Parser.new
status = parser.parse(ParserLexer.new("@x @x @x"))
raise "parse failed #{parser.diagnostics}" unless status == 0 && parser.diagnostics.empty?
checks = parser.result.as(Array(Bool))
expected = Array(Bool).new(36, true) + [false]
raise "literal execution mismatch: #{checks.to_json}" unless checks == expected
puts({status, checks}.to_json)
