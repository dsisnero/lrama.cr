require "./vendor_suffix_composition_spec"
require "json"

describe "latest-vendor standard-library production integration" do
  it "matches the frozen source production graph for the original tagged fixture" do
    source = File.read(File.join(__DIR__, "fixtures", "vendor", "suffix_composition.y"))
    oracle = JSON.parse(File.read(File.join(__DIR__, "fixtures", "vendor", "suffix_latest_productions.json")))
    oracle["source_pin"].as_s.should eq("15a5a018d11f59d04503b7591ce716d35f2bb565")
    expected = oracle["productions"].as_a.map do |row|
      {row[0].as_s, row[1].as_a.map(&.as_s)}
    end
    expected.size.should eq(9)
    actual = VendorSuffixContract.signature(source).map { |row| {row[0], row[1]} }
    actual.should eq(expected)
  end
end

{ {"delimited(A,B,C)", "", "(-1 - 1)"}, {"group(A,B)", "%rule %inline group(X,Y): X Y;\n", "(0 - 1)"} }.each do |call, declaration, offset|
  it "keeps the source stack-index policy through #{call}" do
    source = "%token A B C\n#{declaration}%%\nstart: #{call}[v] { use($:v); };\n"
    VendorSuffixContract.signature(source).last[2].to_s.should contain("use(#{offset})")
  end
end
