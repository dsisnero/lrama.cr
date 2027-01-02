require "./spec_helper"

# Ported from current ruby/lrama spec/lrama/digraph_spec.rb.
describe Lrama::Digraph do
  it "keeps equal nodes distinct when the input uses identity keys" do
    a = [] of Int32
    b = [] of Int32
    base = Hash(Array(Int32), Int32).new.compare_by_identity
    base[a] = 1
    base[b] = 2
    edges = Hash(Array(Int32), Array(Array(Int32))).new.compare_by_identity
    edges[a] = [b]
    edges[b] = [a]

    result = Lrama::Digraph(Array(Int32), Int32).new([a, b], edges, base).compute
    result.size.should eq(2)
    result.values.should eq([3, 3])
    result.compare_by_identity?.should be_true
  end

  # Inferred from the frozen source's equal? SCC termination contract.
  it "closes a whole identity-key component even when every node compares equal" do
    nodes = Array.new(3) { [] of Int32 }
    base = Hash(Array(Int32), Int32).new.compare_by_identity
    edges = Hash(Array(Int32), Array(Array(Int32))).new.compare_by_identity
    nodes.each_with_index do |node, index|
      base[node] = 1 << index
      edges[node] = [nodes[(index + 1) % nodes.size]]
    end
    digraph = Lrama::Digraph(Array(Int32), Int32).new(nodes, edges, base)
    result = digraph.compute
    result.size.should eq(3)
    result.values.should eq([7, 7, 7])
    digraph.compute.same?(result).should be_true
  end

  it "handles an empty graph" do
    Lrama::Digraph(Int32, Int32).new([] of Int32, {} of Int32 => Array(Int32), {} of Int32 => Int32).compute.should be_empty
  end

  it "propagates attributes through cycles and shared dependencies in traversal order" do
    nodes = [:a, :b, :c, :d, :e, :f, :g, :h]
    relation = {:a => [:b, :d], :b => [:c], :c => [:a, :e], :d => [:c, :f], :e => [:f], :f => [:e], :h => [:b]}
    base = nodes.to_h { |node| {node, [node]} }
    result = Lrama::Digraph(Symbol, Array(Symbol)).new(nodes, relation, base).compute
    result.should eq({
      :a => [:a, :b, :c, :e, :f, :d],
      :b => [:a, :b, :c, :e, :f, :d],
      :c => [:a, :b, :c, :e, :f, :d],
      :d => [:a, :b, :c, :e, :f, :d],
      :e => [:e, :f],
      :f => [:e, :f],
      :g => [:g],
      :h => [:h, :a, :b, :c, :e, :f, :d],
    })
    base.should eq(nodes.to_h { |node| {node, [node]} })
  end

  [false, true].each do |cycle|
    it "propagates bitmaps through 10,000 nodes with cycle=#{cycle}" do
      nodes = (0...10_000).to_a
      relation = {} of Int32 => Array(Int32)
      nodes.each_cons_pair { |from_node, to_node| relation[from_node] = [to_node] }
      base = nodes.to_h { |node| {node, 0} }
      base[nodes.last] = cycle ? 2 : 1
      if cycle
        relation[nodes.last] = [nodes.first]
        base[nodes.first] = 1
      end
      result = Lrama::Digraph(Int32, Int32).new(nodes, relation, base).compute
      result.should eq(nodes.to_h { |node| {node, cycle ? 3 : 1} })
    end
  end

  it "handles a native chain beyond the recursive call-stack limit" do
    nodes = (0...100_000).to_a
    relation = {} of Int32 => Array(Int32)
    nodes.each_cons_pair { |from_node, to_node| relation[from_node] = [to_node] }
    base = nodes.to_h { |node| {node, 0} }
    base[nodes.last] = 1
    result = Lrama::Digraph(Int32, Int32).new(nodes, relation, base).compute
    result.size.should eq(nodes.size)
    result.each_value(&.should(eq(1)))
  end

  it "retains native Set attributes and shared component identity on repeated compute" do
    nodes = [:a, :b, :c]
    relation = {:a => [:b], :b => [:a, :c]}
    base = {:a => Set{0}, :b => Set{64}, :c => Set{130}}
    digraph = Lrama::Digraph(Symbol, Set(Int32)).new(nodes, relation, base)
    result = digraph.compute
    result.should eq({:a => Set{0, 64, 130}, :b => Set{0, 64, 130}, :c => Set{130}})
    result[:a].same?(result[:b]).should be_true
    digraph.compute.same?(result).should be_true
    base.should eq({:a => Set{0}, :b => Set{64}, :c => Set{130}})
  end
end
