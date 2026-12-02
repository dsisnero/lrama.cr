require "json"
require_relative "../../lrama/lib/lrama"

%w[zero single multiple common empty].each do |name|
  text = File.read("spec/fixtures/generator_params/#{name}.y")
  # Ruby has no native Crystal lexer declaration. Its removal leaves common
  # parameter syntax/payloads unchanged; output compares every parameter block.
  text = text.sub(/%lexer \{\n.*?\n\}/m, "")
  grammar = Lrama::Parser.new(text, "#{name}.y").parse
  puts [name, grammar.parse_params, grammar.lex_params].to_json
end
