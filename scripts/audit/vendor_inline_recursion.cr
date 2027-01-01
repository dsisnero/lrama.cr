require "../../spec/support/vendor_inline_recursion_observation"

entries = JSON.parse(File.read("spec/fixtures/vendor/recursion/cases.json")).as_a
records = entries.map { |entry| VendorInlineRecursionObservation.observe(entry) }
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/recursion/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native recursion observations changed" unless records == expected
  puts({version: 1, tests: [{id: "vendor-recursion-native", collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
