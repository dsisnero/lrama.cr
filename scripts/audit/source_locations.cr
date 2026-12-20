require "json"
require "../../src/lrama/lexer/grammar_file"
require "../../src/lrama/lexer/location"

def observe(&)
  {"ok", yield}
rescue error
  {"error", error.message}
end

def coordinates(location : Lrama::Lexer::Location)
  {location.first_line, location.first_column, location.last_line, location.last_column}
end

observations = [] of String
cases = JSON.parse(File.read("spec/fixtures/source_locations/cases.json"))
cases["files"].as_a.each_with_index do |entry, index|
  text = entry.as_s
  file = Lrama::Lexer::GrammarFile.new("test.y", text)
  other = Lrama::Lexer::GrammarFile.new("test.y", "different")
  observations << {"file", index, file.text, file.lines, file.inspect, file.lines.same?(file.lines), file == other, file == Lrama::Lexer::GrammarFile.new("other.y", text)}.to_json
end
file = Lrama::Lexer::GrammarFile.new("cache.y", "first\n\n")
lines = file.lines
lines << "injected"
observations << {"cache", file.lines, lines.same?(file.lines), file.text}.to_json
cases["spans"].as_a.each do |entry|
  file = Lrama::Lexer::GrammarFile.new("test.y", entry["text"].as_s)
  span = entry["span"].as_a.map(&.as_i)
  location = Lrama::Lexer::Location.new(file, span[0], span[1], span[2], span[3])
  other = Lrama::Lexer::Location.new(Lrama::Lexer::GrammarFile.new("test.y", "other"), span[0], span[1], span[2], span[3])
  observations << {"span", entry["name"].as_s, location.to_s, "#{location}", observe { location.error_with_carets }, observe { location.generate_error_message("ERROR\nsecond") }, location == other}.to_json
  entry["partials"].as_a.each do |part|
    left, right = part[0].as_i, part[1].as_i
    observations << {"partial", entry["name"].as_s, left, right, observe { coordinates(location.partial_location(left, right)) }}.to_json
  end
end
if ARGV.includes?("--receipt")
  raise "Native location contract changed" unless observations == File.read_lines("spec/fixtures/source_locations/oracle.jsonl")
  puts({version: 1, tests: [{id: "locations-native", collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  observations.each { |observation| puts observation }
end
