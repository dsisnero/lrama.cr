require "./spec_helper"
require "./support/vendor_binding_observation"

describe "Current-source Binding node reconstruction" do
  it "preserves complete nested metadata, aliases, ownership and resolver outcomes" do
    expected = File.read_lines("spec/fixtures/vendor/binding/oracle.jsonl").map { |line| JSON.parse(line) }
    VendorBindingObservation.records.should eq(expected)
  end
end
