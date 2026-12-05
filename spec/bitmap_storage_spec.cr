require "./spec_helper"

describe Lrama::Bitmap::Bitmap do
  it "sets, queries and clears positions across bitmap boundaries" do
    bitmap = Lrama::Bitmap::Bitmap.new
    [0, 31, 32, 63, 64, 65, 127, 128, 1000].each do |position|
      bitmap.includes?(position).should be_false
      (bitmap << position).same?(bitmap).should be_true
      bitmap.includes?(position).should be_true
      bitmap << position
    end
    bitmap.size.should eq(9)
    bitmap.includes?(-1).should be_false
    bitmap.includes?(1001).should be_false
    bitmap.delete(63).should be_true
    bitmap.delete(63).should be_false
    bitmap.delete(-1).should be_false
    bitmap.delete(1000)
    bitmap.delete(2000)
    Lrama::Bitmap.to_array(bitmap).should eq([0, 31, 32, 64, 65, 127, 128])
    bitmap.clear.same?(bitmap).should be_true
    bitmap.should be_empty
    bitmap.size.should eq(0)
  end

  it "compares and hashes content independently of insertion order or former capacity" do
    first = Lrama::Bitmap.from_array([128, 63, 0, 63])
    second = Lrama::Bitmap.from_array([0, 63])
    second << 128
    second << 1000
    second.delete(1000)
    first.should eq(second)
    first.hash.should eq(second.hash)
    cache = {first => "found"}
    cache[second].should eq("found")
    (first & Lrama::Bitmap.from_integer(1)).should eq(Lrama::Bitmap::Bitmap.new)
    (first & Lrama::Bitmap.from_integer(1)).hash.should eq(Lrama::Bitmap::Bitmap.new.hash)
    second.delete(128)
    second.should_not eq(first)
  end

  it "keeps copies and union/intersection results independent" do
    first = Lrama::Bitmap.from_array([0, 63, 64])
    second = Lrama::Bitmap.from_array([63, 128])
    union = first | second
    intersection = first & second
    copy = first.dup
    copy.delete(0)
    union << 1000
    intersection.delete(63)
    Lrama::Bitmap.to_array(first).should eq([0, 63, 64])
    Lrama::Bitmap.to_array(second).should eq([63, 128])
    Lrama::Bitmap.to_array(copy).should eq([63, 64])
    Lrama::Bitmap.to_array(union).should eq([0, 63, 64, 128, 1000])
    intersection.should be_empty
  end

  it "keeps predicate iteration on the original snapshot if the caller mutates storage" do
    bitmap = Lrama::Bitmap.from_array([0, 64, 128])
    visited = [] of Int32
    Lrama::Bitmap.any?(bitmap) do |position|
      visited << position
      bitmap.clear
      bitmap << 256
      false
    end.should be_false
    visited.should eq([0, 64, 128])
    Lrama::Bitmap.to_array(bitmap).should eq([256])
  end

  it "propagates bitmap attributes through a Digraph component without mutating its bases" do
    base = {:a => Lrama::Bitmap.from_integer(0), :b => Lrama::Bitmap.from_integer(64), :c => Lrama::Bitmap.from_integer(128)}
    graph = Lrama::Digraph(Symbol, Lrama::Bitmap::Bitmap).new([:a, :b, :c], {:a => [:b], :b => [:a, :c]}, base)
    result = graph.compute
    Lrama::Bitmap.to_array(result[:a]).should eq([0, 64, 128])
    result[:a].same?(result[:b]).should be_true
    Lrama::Bitmap.to_array(result[:c]).should eq([128])
    Lrama::Bitmap.to_array(base[:a]).should eq([0])
    Lrama::Bitmap.to_array(base[:b]).should eq([64])
    graph.compute.same?(result).should be_true
  end

  it "matches a Boolean-array membership model over deterministic mutation sequences" do
    random = Random.new(42)
    bitmap = Lrama::Bitmap::Bitmap.new
    reference = Array.new(2048, false)
    500.times do
      position = random.rand(reference.size)
      if random.rand(2) == 0
        bitmap << position
        reference[position] = true
      else
        bitmap.delete(position).should eq(reference[position])
        reference[position] = false
      end
      expected = reference.each_index.select { |index| reference[index] }.to_a
      Lrama::Bitmap.to_array(bitmap).should eq(expected)
      bitmap.size.should eq(expected.size)
      other_positions = Array.new(12) { random.rand(reference.size) }
      other = Lrama::Bitmap.from_array(other_positions)
      Lrama::Bitmap.to_array(bitmap | other).should eq((expected + other_positions).uniq.sort!)
      Lrama::Bitmap.to_array(bitmap & other).should eq(expected.select { |index| other_positions.includes?(index) })
    end
  end
end
