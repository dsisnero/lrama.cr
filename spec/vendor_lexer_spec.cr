require "./spec_helper"
require "./support/vendor_lexer_observation"

oracles = File.read_lines("spec/fixtures/vendor/lexer/oracle.jsonl").map { |line| JSON.parse(line) }
JSON.parse(File.read("spec/fixtures/vendor/lexer/cases.json")).as_a.each do |entry|
  it "preserves frozen-source #{entry["name"].as_s}" do
    oracle = oracles.find { |row| row["name"] == entry["name"] } || raise "Missing source observation"
    VendorLexerObservation.observe(entry).should eq(oracle)
  end
end
