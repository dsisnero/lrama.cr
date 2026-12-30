require "./spec_helper"
require "./support/vendor_current_observation"

oracles = File.read_lines("spec/fixtures/vendor/current/oracle.jsonl").map { |line| JSON.parse(line) }
JSON.parse(File.read("spec/fixtures/vendor/current/cases.json")).as_a.each do |entry|
  it "preserves current-source #{entry["name"].as_s}" do
    oracle = oracles.find { |row| row["name"] == entry["name"] } || raise "Missing source observation"
    VendorCurrentObservation.observe(entry).should eq(oracle)
  end
end
