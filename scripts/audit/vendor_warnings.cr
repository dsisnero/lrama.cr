require "../../spec/support/vendor_warning_observation"

entries = JSON.parse(File.read("spec/fixtures/vendor/warnings/cases.json")).as_a
records = entries.map { |entry| VendorWarningObservation.observe(entry) }
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/warnings/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native warning observations changed" unless records == expected
  puts({version: 1, tests: [{id: "vendor-warnings-native", collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |record| puts record.to_json }
end
