require "./spec_helper"

describe Lrama::Grammar::Counter do
  it "increments and returns previous value" do
    counter = Lrama::Grammar::Counter.new(3)
    counter.increment.should eq 3
    counter.increment.should eq 4
  end
end

describe Lrama::Grammar::Counter do
  it "increments through negative values and zero" do
    counter = Lrama::Grammar::Counter.new(-2)
    Array.new(4) { counter.increment }.should eq([-2, -1, 0, 1])
  end

  it "keeps separate counters independent" do
    first = Lrama::Grammar::Counter.new(0)
    second = Lrama::Grammar::Counter.new(10)
    first.increment.should eq(0)
    second.increment.should eq(10)
    first.increment.should eq(1)
  end

  it "preserves values near the Int32 maximum" do
    counter = Lrama::Grammar::Counter.new(Int32::MAX - 2)
    counter.increment.should eq(2_147_483_645)
    counter.increment.should eq(2_147_483_646)
  end
end

describe Lrama::Grammar::Counter do
  it "returns the Int32 maximum before continuing beyond it" do
    counter = Lrama::Grammar::Counter.new(Int32::MAX - 1)
    Array.new(4) { counter.increment }.should eq([2_147_483_646_i64, 2_147_483_647_i64, 2_147_483_648_i64, 2_147_483_649_i64])
  end
end

describe Lrama::Grammar::Counter do
  it "accepts primitive integers outside Int32" do
    counter = Lrama::Grammar::Counter.new(UInt128::MAX)
    counter.increment.should eq(UInt128::MAX.to_big_i)
    counter.increment.should eq(UInt128::MAX.to_big_i + 1)
    negative = Lrama::Grammar::Counter.new(Int128::MIN)
    negative.increment.should eq(Int128::MIN.to_big_i)
    negative.increment.should eq(Int128::MIN.to_big_i + 1)
  end

  it "retains arbitrary precision and returned values without mutating a shared seed" do
    seed = BigInt.new("1" + "0" * 100)
    first = Lrama::Grammar::Counter.new(seed)
    second = Lrama::Grammar::Counter.new(seed)
    retained = first.increment
    first.increment.should eq(seed + 1)
    second.increment.should eq(seed)
    retained.should eq(seed)
    seed.to_s.should eq("1" + "0" * 100)
    negative = Lrama::Grammar::Counter.new(-seed)
    Array.new(3) { negative.increment }.should eq([-seed, -seed + 1, -seed + 2])
  end

  it "checks rule ID bounds before consuming the value" do
    counter = Lrama::Grammar::Counter.new(Int32::MAX)
    counter.increment_rule_id.should eq(Int32::MAX)
    expect_raises(OverflowError, "Rule ID 2147483648 is outside the Int32 range") do
      counter.increment_rule_id
    end
    counter.increment.should eq(2_147_483_648_i64)
    negative = Lrama::Grammar::Counter.new(Int32::MIN.to_i64 - 1)
    expect_raises(OverflowError) { negative.increment_rule_id }
    negative.increment.should eq(Int32::MIN.to_i64 - 1)
    negative.increment_rule_id.should eq(Int32::MIN)
  end
end
