require "../../spec/support/vendor_context_observation"

records = ARGV.includes?("--dominance") ? VendorContextObservation.dominance_records : VendorContextObservation.records
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/context/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native context observations changed" unless records == expected
  dominance = VendorContextObservation.dominance_records
  dominance_expected = File.read_lines("spec/fixtures/vendor/context/dominance.jsonl").map { |line| JSON.parse(line) }
  raise "Native dominance observations changed" unless dominance == dominance_expected
  count = records.size + dominance.size
  puts({version: 1, tests: [{id: "vendor-context-native", collected: count, executed: count, passed: count, skipped: 0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
