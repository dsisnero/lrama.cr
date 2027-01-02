require "json"
require "../../src/lrama"

module VendorDigraphObservation
  def self.node_id(nodes : Array(Int32), key : Int32)
    nodes.index(key) || raise "Unknown result key"
  end

  def self.node_id(nodes : Array(Array(Int32)), key : Array(Int32))
    nodes.index(&.same?(key)) || raise "Unknown result key"
  end

  def self.normalize(value : Int32)
    JSON::Any.new(value.to_i64)
  end

  def self.normalize(value : Array(Int32))
    JSON.parse(value.to_json)
  end

  def self.normalize(value : Set(Int32))
    JSON.parse(value.to_a.sort.to_json)
  end

  def self.groups(values : Array(Array(Int32)))
    values.map { |value| values.index(&.same?(value)) }
  end

  def self.groups(values)
    nil
  end

  def self.shares_base(values : Array(Array(Int32)), keys : Array(K), base : Hash(K, Array(Int32))) forall K
    values.map_with_index { |value, index| value.same?(base[keys[index]]) }
  end

  def self.shares_base(values, keys, base)
    nil
  end

  def self.observe(graph, nodes, base) : JSON::Any
    result = graph.compute
    values = result.values
    JSON.parse({entries: result.map { |node, value| {node_id(nodes, node), normalize(value)} },
                identity: result.compare_by_identity?, groups: groups(values),
                shares_base: shares_base(values, result.keys, base),
                repeated_same: graph.compute.same?(result)}.to_json)
  end

  def self.scalar_base(nodes : Array(K), identity : Bool) forall K
    base = Hash(K, Int32).new
    base.compare_by_identity if identity
    nodes.each_with_index { |node, index| base[node] = 1 << index }
    base
  end

  def self.array_base(nodes : Array(K), identity : Bool) forall K
    base = Hash(K, Array(Int32)).new
    base.compare_by_identity if identity
    nodes.each_with_index { |node, index| base[node] = [index] }
    base
  end

  def self.set_base(nodes : Array(K), identity : Bool) forall K
    base = Hash(K, Set(Int32)).new
    base.compare_by_identity if identity
    positions = [0, 64, 130]
    nodes.each_with_index { |node, index| base[node] = Set{positions[index % positions.size]} }
    base
  end

  def self.edges_for(entry, nodes : Array(K), identity, reverse_edges) forall K
    edges = Hash(K, Array(K)).new
    edges.compare_by_identity if identity
    entry["edges"].as_a.each_with_index do |neighbors, index|
      next if neighbors.as_a.empty?
      successors = neighbors.as_a.map { |id| nodes[id.as_i] }
      edges[nodes[index]] = reverse_edges ? successors.reverse : successors
    end
    edges
  end

  def self.matrix_record(entry, nodes, edges, base, identity, reverse, reverse_edges, kind)
    before = base.values.map { |value| normalize(value) }.to_json
    graph = Lrama::Digraph.new(reverse ? nodes.reverse : nodes, edges, base)
    value = observe(graph, nodes, base)
    raise "Base attributes mutated" unless before == base.values.map { |item| normalize(item) }.to_json
    JSON.parse({name: entry["name"], identity: identity, reverse: reverse,
                reverse_edges: reverse_edges, kind: kind, value: value}.to_json)
  end

  def self.append_matrix(records, entry, nodes, identity)
    [false, true].each do |reverse|
      [false, true].each do |reverse_edges|
        edges = edges_for(entry, nodes, identity, reverse_edges)
        records << matrix_record(entry, nodes, edges, scalar_base(nodes, identity), identity, reverse, reverse_edges, "scalar")
        records << matrix_record(entry, nodes, edges, array_base(nodes, identity), identity, reverse, reverse_edges, "array")
        records << matrix_record(entry, nodes, edges, set_base(nodes, identity), identity, reverse, reverse_edges, "set")
      end
    end
  end

  def self.retained_inputs
    nodes = [0, 1, 2]
    roots = [0]
    edges = {0 => [] of Int32}
    base = {0 => 1, 1 => 2, 2 => 4}
    graph = Lrama::Digraph.new(roots, edges, base)
    roots << 1
    edges[0] << 2
    base[2] = 8
    JSON.parse({name: "retained-inputs", value: observe(graph, nodes, base)}.to_json)
  end

  def self.cached_inputs
    nodes = [0, 1, 2]
    roots = [0]
    edges = {0 => [1]}
    base = {0 => 1, 1 => 2, 2 => 4}
    graph = Lrama::Digraph.new(roots, edges, base)
    before = observe(graph, nodes, base)
    base[1] = 8
    edges[2] = [0]
    roots << 2
    JSON.parse({name: "cached-and-added-node", before: before, value: observe(graph, nodes, base)}.to_json)
  end

  def self.identity_content
    nodes = Array.new(3) { [] of Int32 }
    base = Hash(Array(Int32), Int32).new.compare_by_identity
    edges = Hash(Array(Int32), Array(Array(Int32))).new.compare_by_identity
    nodes.each_with_index do |node, index|
      base[node] = 1 << index
      edges[node] = [nodes[(index + 1) % nodes.size]]
    end
    graph = Lrama::Digraph.new(nodes, edges, base)
    nodes[1] << 42
    JSON.parse({name: "identity-key-content-edit", value: observe(graph, nodes, base)}.to_json)
  end

  def self.mixed_modes(identity)
    nodes = Array.new(2) { [] of Int32 }
    base = Hash(Array(Int32), Int32).new
    base.compare_by_identity if identity
    edges = Hash(Array(Int32), Array(Array(Int32))).new
    edges.compare_by_identity unless identity
    nodes.each_with_index do |node, index|
      base[node] = 1 << index
      edges[node] = [nodes[1 - index]]
    end
    graph = Lrama::Digraph.new(nodes, edges, base)
    JSON.parse({name: "mixed-hash-modes-#{identity}", value: observe(graph, nodes, base)}.to_json)
  end

  def self.array_aliases
    nodes = [0, 1, 2]
    base = array_base(nodes, false)
    graph = Lrama::Digraph.new(nodes, {0 => [1], 1 => [0]}, base)
    before = observe(graph, nodes, base)
    result = graph.compute
    result[0] << 9
    result[2] << 8
    JSON.parse({name: "array-result-aliases", before: before,
                value: observe(graph, nodes, base), base: base.values}.to_json)
  end

  def self.deep(size, cycle)
    nodes = (0...size).to_a
    edges = {} of Int32 => Array(Int32)
    nodes.each_cons_pair { |from_node, to_node| edges[from_node] = [to_node] }
    edges[nodes.last] = [nodes.first] if cycle
    base = nodes.to_h { |node| {node, 0} }
    base[nodes.first] = 2 if cycle
    base[nodes.last] = 1
    graph = Lrama::Digraph.new(nodes, edges, base)
    result = graph.compute
    expected = cycle ? 3 : 1
    raise "Incomplete deep result" unless result.size == size && result.values.all? { |value| value == expected }
    JSON.parse({name: "deep", size: size, cycle: cycle, count: result.size,
                all_values_correct: true, complete_key_order: result.keys == nodes,
                repeated_same: graph.compute.same?(result),
                base_endpoints: {base[nodes.first], base[nodes.last]}}.to_json)
  end

  def self.records
    result = [] of JSON::Any
    cases = JSON.parse(File.read("spec/fixtures/vendor/digraph/cases.json")).as_a
    raise "Incomplete graph matrix" unless cases.size == 532
    cases.each do |entry|
      size = entry["edges"].as_a.size
      append_matrix(result, entry, (0...size).to_a, false)
      append_matrix(result, entry, Array.new(size) { [] of Int32 }, true)
    end
    result << retained_inputs << cached_inputs << identity_content
    [false, true].each { |identity| result << mixed_modes(identity) }
    result << array_aliases
    [10_000, 100_000].each do |size|
      [false, true].each { |cycle| result << deep(size, cycle) }
    end
    raise "Incomplete Digraph observations" unless result.size == 12_778
    result
  end
end
