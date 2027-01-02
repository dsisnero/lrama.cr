require "./spec_helper"
require "./support/vendor_digraph_observation"

describe "Current-source generic Digraph observations" do
  it "preserves 12,778 complete SCC, identity, mutation, ordering and deep-graph observations" do
    expected = File.read_lines("spec/fixtures/vendor/digraph/oracle.jsonl").map { |line| JSON.parse(line) }
    records = VendorDigraphObservation.records
    records.size.should eq(12_778)
    records.should eq(expected)
  end
end
