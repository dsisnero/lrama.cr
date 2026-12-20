require 'json'
source_root = ARGV.fetch(0, 'lrama')
require File.expand_path('lib/lrama/lexer/grammar_file', source_root)
require File.expand_path('lib/lrama/lexer/location', source_root)

def observe
  ['ok', yield]
rescue => error
  ['error', error.message]
end

def coordinates(location)
  [location.first_line, location.first_column, location.last_line, location.last_column]
end

observations = []
cases = JSON.parse(File.read('spec/fixtures/source_locations/cases.json'))
cases.fetch('files').each_with_index do |text, index|
  file = Lrama::Lexer::GrammarFile.new('test.y', text)
  other = Lrama::Lexer::GrammarFile.new('test.y', 'different')
  observations << ['file',index,file.text,file.lines,file.inspect,file.lines.equal?(file.lines),file == other,file == Lrama::Lexer::GrammarFile.new('other.y',text)].to_json
end
file = Lrama::Lexer::GrammarFile.new('cache.y', "first\n\n")
lines = file.lines
lines << 'injected'
observations << ['cache',file.lines,lines.equal?(file.lines),file.text].to_json
cases.fetch('spans').each do |entry|
  file = Lrama::Lexer::GrammarFile.new('test.y', entry.fetch('text'))
  span = entry.fetch('span')
  location = Lrama::Lexer::Location.new(grammar_file: file, first_line: span[0], first_column: span[1], last_line: span[2], last_column: span[3])
  observations << ['span',entry.fetch('name'),location.to_s,"#{location}",observe {location.error_with_carets},observe {location.generate_error_message("ERROR\nsecond")},location == Lrama::Lexer::Location.new(grammar_file: Lrama::Lexer::GrammarFile.new('test.y','other'), first_line: span[0], first_column: span[1], last_line: span[2], last_column: span[3])].to_json
  entry.fetch('partials').each do |left,right|
    observations << ['partial',entry.fetch('name'),left,right,observe {coordinates(location.partial_location(left,right))}].to_json
  end
end
if ARGV.include?('--receipt')
  abort 'Source location contract changed' unless observations == File.readlines('spec/fixtures/source_locations/oracle.jsonl',chomp:true)
  puts JSON.generate(version:1, tests:[{id:'locations-source',collected:observations.size,executed:observations.size,passed:observations.size,skipped:0}])
else
  puts observations
end
