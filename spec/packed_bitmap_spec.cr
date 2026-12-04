require "./spec_helper"

describe Lrama::Bitmap::Bitmap do
  it "sets, queries and clears positions across word boundaries" do
    bitmap = Lrama::Bitmap::Bitmap.new
    [0, 31, 32, 63, 64, 65, 127, 128, 1000].each do |position|
      bitmap[position].should be_false
      (bitmap << position).same?(bitmap).should be_true
      bitmap[position].should be_true
      bitmap[position] = true
    end
    bitmap.size.should eq(9)
    bitmap[-1].should be_false
    bitmap[1001].should be_false
    bitmap.delete(63).should be_true
    bitmap.delete(63).should be_false
    bitmap.delete(-1).should be_false
    bitmap[1000] = false
    bitmap[2000] = false
    bitmap.to_a.should eq([0, 31, 32, 64, 65, 127, 128])
    bitmap.clear.same?(bitmap).should be_true
    bitmap.should be_empty
    bitmap.size.should eq(0)
    expect_raises(ArgumentError, "Negative bitmap position") { bitmap << -1 }
  end

  it "compares and hashes content independently of insertion order or former capacity" do
    first = Lrama::Bitmap.from_array([128, 63, 0, 63])
    second = Lrama::Bitmap.from_array([0, 63])
    second[128] = true
    second[1000] = true
    second[1000] = false
    first.should eq(second)
    first.hash.should eq(second.hash)
    cache = {first => "found"}
    cache[second].should eq("found")
    (first & Lrama::Bitmap.from_integer(1)).should eq(Lrama::Bitmap::Bitmap.new)
    (first & Lrama::Bitmap.from_integer(1)).hash.should eq(Lrama::Bitmap::Bitmap.new.hash)
    second[128] = false
    second.should_not eq(first)
  end

  it "keeps copies and union/intersection results independent" do
    first = Lrama::Bitmap.from_array([0, 63, 64])
    second = Lrama::Bitmap.from_array([63, 128])
    union = first | second
    intersection = first & second
    copy = first.dup
    copy[0] = false
    union[1000] = true
    intersection[63] = false
    first.to_a.should eq([0, 63, 64])
    second.to_a.should eq([63, 128])
    copy.to_a.should eq([63, 64])
    union.to_a.should eq([0, 63, 64, 128, 1000])
    intersection.should be_empty
  end

  it "keeps predicate iteration on the original snapshot if the caller mutates storage" do
    bitmap = Lrama::Bitmap.from_array([0, 64, 128])
    visited = [] of Int32
    Lrama::Bitmap.any?(bitmap) do |position|
      visited << position
      bitmap.clear
      bitmap[256] = true
      false
    end.should be_false
    visited.should eq([0, 64, 128])
    bitmap.to_a.should eq([256])
  end

  it "propagates packed attributes through a Digraph component without mutating its bases" do
    base = {:a => Lrama::Bitmap.from_integer(0), :b => Lrama::Bitmap.from_integer(64), :c => Lrama::Bitmap.from_integer(128)}
    graph = Lrama::Digraph(Symbol, Lrama::Bitmap::Bitmap).new([:a, :b, :c], {:a => [:b], :b => [:a, :c]}, base)
    result = graph.compute
    result[:a].to_a.should eq([0, 64, 128])
    result[:a].same?(result[:b]).should be_true
    result[:c].to_a.should eq([128])
    base[:a].to_a.should eq([0])
    base[:b].to_a.should eq([64])
    graph.compute.same?(result).should be_true
  end

  it "matches Set membership and algebra over deterministic mutation sequences" do
    random = Random.new(42)
    bitmap = Lrama::Bitmap::Bitmap.new
    reference = Set(Int32).new
    500.times do
      position = random.rand(2048)
      if random.rand(2) == 0
        bitmap << position
        reference << position
      else
        bitmap.delete(position).should eq(reference.delete(position))
      end
      bitmap.to_a.should eq(reference.to_a.sort!)
      bitmap.size.should eq(reference.size)
      other_positions = Array.new(12) { random.rand(2048) }
      other = Lrama::Bitmap.from_array(other_positions)
      (bitmap | other).to_a.should eq((reference | other_positions.to_set).to_a.sort!)
      (bitmap & other).to_a.should eq((reference & other_positions.to_set).to_a.sort!)
    end
  end
end
