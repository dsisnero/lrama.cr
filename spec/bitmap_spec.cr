require "./spec_helper"

# Ported from ruby/lrama spec/lrama/bitmap_spec.rb at b5eba1e.
# Expected integer bitsets are expressed as ascending native bit positions.
describe Lrama::Bitmap do
  it "converts arrays into native bitmaps with the upstream bit membership" do
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([] of Int32)).should eq([] of Int32)
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([0])).should eq([0])
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([1])).should eq([1])
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([2, 3])).should eq([2, 3])
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([6, 4])).should eq([4, 6])
  end

  it "converts each integer position into a singleton bitmap" do
    (0..6).each do |position|
      Lrama::Bitmap.to_array(Lrama::Bitmap.from_integer(position)).should eq([position])
    end
  end

  it "converts bitmaps into ascending arrays" do
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([] of Int32)).should eq([] of Int32)
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([0])).should eq([0])
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([1])).should eq([1])
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([2, 3])).should eq([2, 3])
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([6, 4])).should eq([4, 6])
  end

  it "converts bitmaps into the upstream boolean array cases" do
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([] of Int32), 1).should eq([false])
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([0]), 1).should eq([true])
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([0]), 2).should eq([true, false])
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([1]), 2).should eq([false, true])
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([2, 3]), 4).should eq([false, false, true, true])
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([2, 3]), 7).should eq([false, false, true, true, false, false, false])
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([6, 4]), 7).should eq([false, false, false, false, true, false, true])
  end

  it "ignores negative positions as Ruby left shifts do" do
    Lrama::Bitmap.from_integer(-1).should be_empty
    Lrama::Bitmap.from_integer(Int32::MIN).should be_empty
    Lrama::Bitmap.to_array(Lrama::Bitmap.from_array([-4, 3, -1, 1])).should eq([1, 3])
  end

  it "deduplicates and sorts positions beyond a machine-word bitmap" do
    bitmap = Lrama::Bitmap.from_array([1000, 64, 6, 4, 6])
    Lrama::Bitmap.to_array(bitmap).should eq([4, 6, 64, 1000])
    Lrama::Bitmap.to_array(bitmap | Lrama::Bitmap.from_array([5, 4])).should eq([4, 5, 6, 64, 1000])
    Lrama::Bitmap.to_array(bitmap & Lrama::Bitmap.from_array([64, 4])).should eq([4, 64])
  end

  it "does not mutate bitmap storage when ordering or returning an array" do
    bitmap = Lrama::Bitmap.from_array([6, 4])
    values = Lrama::Bitmap.to_array(bitmap)
    values << 9
    Lrama::Bitmap.to_array(bitmap).should eq([4, 6])
    Lrama::Bitmap.to_array(bitmap).should eq([4, 6])
  end

  it "honors boolean array bounds" do
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([0, 3, 1000]), 2).should eq([true, false])
    Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([0]), 0).should eq([] of Bool)
    expect_raises(ArgumentError) { Lrama::Bitmap.to_bool_array(Lrama::Bitmap.from_array([0]), -1) }
  end

  # Current upstream bitmap_spec.rb .any? cases, using native bitmap storage.
  it "returns false without yielding for an empty bitmap" do
    Lrama::Bitmap.any?(Lrama::Bitmap.from_array([] of Int32)) { raise "unexpected bit" }.should be_false
  end

  it "stops at the first matching bit across integer word boundaries" do
    visited = [] of Int32
    bitmap = Lrama::Bitmap.from_array([130, 64, 0])
    result = Lrama::Bitmap.any?(bitmap) do |index|
      visited << index
      index == 64
    end
    result.should be_true
    visited.should eq([0, 64])
    Lrama::Bitmap.to_array(bitmap).should eq([0, 64, 130])
  end

  it "returns false after testing every set bit when none match" do
    visited = [] of Int32
    result = Lrama::Bitmap.any?(Lrama::Bitmap.from_array([130, 0])) do |index|
      visited << index
      index == 129
    end
    result.should be_false
    visited.should eq([0, 130])
  end

  it "preserves truthy block results and propagates exceptions" do
    bitmap = Lrama::Bitmap.from_array([4, 6])
    Lrama::Bitmap.any?(bitmap) { 0 }.should be_true
    Lrama::Bitmap.any?(bitmap) { nil }.should be_false
    expect_raises(Exception, "predicate failed") do
      Lrama::Bitmap.any?(bitmap) { raise "predicate failed" }
    end
    Lrama::Bitmap.to_array(bitmap).should eq([4, 6])
  end
end
