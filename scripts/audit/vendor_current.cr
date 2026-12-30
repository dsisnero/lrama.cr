require "../../spec/support/vendor_current_observation"

entries = JSON.parse(File.read("spec/fixtures/vendor/current/cases.json")).as_a
records = entries.map { |entry| VendorCurrentObservation.observe(entry) }
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/current/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native current-source observations changed" unless records == expected
  puts({version: 1, tests: [{id: "vendor-current-native", collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |record| puts record.to_json }
end
