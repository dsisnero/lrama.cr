require "../../spec/support/vendor_lexer_observation"

JSON.parse(File.read("spec/fixtures/vendor/lexer/cases.json")).as_a.each do |entry|
  puts VendorLexerObservation.observe(entry).to_json
end
