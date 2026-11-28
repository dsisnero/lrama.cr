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

  it "matches upstream through the last successful Int32 increments" do
    counter = Lrama::Grammar::Counter.new(Int32::MAX - 2)
    counter.increment.should eq(2_147_483_645)
    counter.increment.should eq(2_147_483_646)
  end
end
