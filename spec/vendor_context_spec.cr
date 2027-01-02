require "./spec_helper"
require "./support/vendor_context_observation"

expected = File.read_lines("spec/fixtures/vendor/context/oracle.jsonl").map { |line| JSON.parse(line) }
records = VendorContextObservation.records
raise "Incomplete context corpus" unless records.size == 416 && expected.size == records.size
records.each_with_index do |record, index|
  it "preserves complete context tables #{record["name"]}/#{record["mode"]}/#{record["keep"]}/#{record["shuffled"]}/#{record["unit"]}/#{record["preserve"]}" do
    record.should eq(expected[index])
  end
end

describe "Current source IELR conflict dominance" do
  dominance_expected = File.read_lines("spec/fixtures/vendor/context/dominance.jsonl").map { |line| JSON.parse(line) }
  dominance_records = VendorContextObservation.dominance_records
  it "preserves source winners and input order for 1,024 action selections" do
    dominance_records.size.should eq(1024)
    dominance_records.should eq(dominance_expected)
  end
end
