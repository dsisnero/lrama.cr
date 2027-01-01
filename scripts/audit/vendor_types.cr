require "../../spec/support/vendor_types_observation"

records = JSON.parse(File.read("spec/fixtures/vendor/types/cases.json")).as_a.map { |entry| VendorTypesObservation.observe(entry) }
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/types/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native type observations changed" unless records == expected
  puts({version: 1, tests: [{id: "vendor-types-native", collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
