require "../../spec/support/vendor_digraph_observation"

records = VendorDigraphObservation.records
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/digraph/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native Digraph observations changed" unless records == expected
  puts({version: 1, tests: [{id: "vendor-digraph-native", collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |record| puts record.to_json }
end
