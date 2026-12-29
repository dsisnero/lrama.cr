# ameba:disable Lint/SpecFilename
# Explicit required U0 acceptance target; not discovered by the default spec glob.
require "../vendor_suffix_composition_spec"

describe "latest-vendor typed standard-library acceptance" do
  it "matches explicit standard-library calls with nested arguments, aliases and tags" do
    source = File.read(File.join(__DIR__, "..", "fixtures", "vendor", "suffix_composition.y"))
    expanded = source
      .sub("terminated(X, ';')*", "list(terminated(X, ';'))")
      .sub("preceded('=', A)?", "option(preceded('=', A))")
      .sub("delimited('(', A, ')')+", "nonempty_list(delimited('(', A, ')'))")
    expected = VendorSuffixContract.signature(expanded)
    expected.should_not be_empty
    VendorSuffixContract.signature(source).should eq(expected)
  end
end
