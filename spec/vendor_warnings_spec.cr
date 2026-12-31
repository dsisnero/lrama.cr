require "./spec_helper"
require "./support/vendor_warning_observation"

oracles = File.read_lines("spec/fixtures/vendor/warnings/oracle.jsonl").map { |line| JSON.parse(line) }
JSON.parse(File.read("spec/fixtures/vendor/warnings/cases.json")).as_a.each do |entry|
  it "preserves frozen-source warning #{entry["name"].as_s}" do
    oracle = oracles.find { |row| row["name"] == entry["name"] } || raise "Missing source observation"
    VendorWarningObservation.observe(entry).should eq(oracle)
  end
end
