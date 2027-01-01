require "../../spec/support/vendor_parameter_error_observation"

entries = JSON.parse(File.read("spec/fixtures/vendor/parameter_errors/cases.json")).as_a
records = entries.map { |entry| VendorParameterErrorObservation.observe(entry) }
if ARGV.includes?("--receipt")
  expected = File.read_lines("spec/fixtures/vendor/parameter_errors/oracle.jsonl").map { |line| JSON.parse(line) }
  raise "Native parameter-error observations changed" unless records == expected
  puts({version: 1, tests: [{id: "vendor-parameter-errors-native", collected: records.size, executed: records.size, passed: records.size, skipped: 0}]}.to_json)
else
  records.each { |row| puts row.to_json }
end
