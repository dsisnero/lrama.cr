require "./spec_helper"

# Common contracts from pinned grammar/reference.rb. Shared-object mutation
# differs in the current port and remains an explicit, unresolved audit item.
describe Lrama::Grammar::Reference do
  it "retains supplied fields and defaults optional fields to nil" do
    reference = Lrama::Grammar::Reference.new(:dollar, 2, 6)
    reference.type.should eq(:dollar)
    reference.first_column.should eq(2)
    reference.last_column.should eq(6)
    reference.name.should be_nil
    reference.number.should be_nil
    reference.index.should be_nil
    reference.ex_tag.should be_nil
    reference.value.should be_nil
  end

  it "prefers a name over a numeric reference, including an empty name" do
    reference = Lrama::Grammar::Reference.new(:dollar, 0, 2, name: "expr", number: 1)
    reference.value.should eq("expr")
    reference.name = ""
    reference.value.should eq("")
  end

  it "uses a numeric reference when the name is absent, including zero" do
    reference = Lrama::Grammar::Reference.new(:at, 0, 2, number: 0)
    reference.value.should eq(0)
    reference.number = 2
    reference.index = 3
    reference.value.should eq(2)
    reference.index.should eq(3)
  end

  it "compares field values and distinguishes source spans" do
    first = Lrama::Grammar::Reference.new(:dollar, 1, 5, name: "expr", number: 1, index: 2)
    same = Lrama::Grammar::Reference.new(:dollar, 1, 5, name: "expr", number: 1, index: 2)
    different = Lrama::Grammar::Reference.new(:dollar, 1, 6, name: "expr", number: 1, index: 2)
    first.should eq(same)
    first.should_not eq(different)
  end
end
