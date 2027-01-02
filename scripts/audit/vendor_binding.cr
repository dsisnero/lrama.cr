require "../../spec/support/vendor_binding_observation"

records = VendorBindingObservation.records
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/binding/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native binding observations changed" unless records == expected
  puts({version: 1, tests: [{id: "vendor-binding-native", collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |record| puts record.to_json }
end
