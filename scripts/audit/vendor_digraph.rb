require 'json'

root = File.expand_path(ARGV.fetch(0))
if File.exist?(File.join(root, '.git')) || !ARGV.include?('--receipt')
  raise 'Unexpected source pin' unless IO.popen(['git', '-C', root, 'rev-parse', 'HEAD'], &:read).strip == '15a5a018d11f59d04503b7591ce716d35f2bb565'
  raise 'Dirty source' unless system('git', '-C', root, 'diff', '--quiet', 'HEAD', '--')
end
require File.join(root, 'lib/lrama')

def node_id(nodes, key)
  nodes.index { |node| node.equal?(key) } || raise('Unknown result key')
end

def normalize(value, kind)
  kind == 'set' ? Lrama::Bitmap.to_array(value) : value
end

def observe(graph, nodes, base, kind)
  result = graph.compute
  values = result.values
  {
    entries: result.map { |node, value| [node_id(nodes, node), normalize(value, kind)] },
    identity: result.compare_by_identity?,
    groups: kind == 'array' ? values.map { |value| values.index { |other| other.equal?(value) } } : nil,
    shares_base: kind == 'array' ? result.map { |node, value| value.equal?(base[node]) } : nil,
    repeated_same: graph.compute.equal?(result)
  }
end

def attributes(nodes, kind, identity)
  base = {}
  base.compare_by_identity if identity
  nodes.each_with_index do |node, index|
    base[node] = case kind
                 when 'scalar' then 1 << index
                 when 'array' then [index]
                 when 'set' then 1 << [0, 64, 130][index % 3]
                 else raise 'Unknown attribute kind'
                 end
  end
  base
end

records = []
cases = JSON.parse(File.read('spec/fixtures/vendor/digraph/cases.json'))
raise 'Incomplete graph matrix' unless cases.size == 532
cases.each do |entry|
  [false, true].product([false, true], [false, true], %w[scalar array set]).each do |identity, reverse, reverse_edges, kind|
    nodes = identity ? Array.new(entry.fetch('edges').size) { [] } : (0...entry.fetch('edges').size).to_a
    edges = {}
    edges.compare_by_identity if identity
    entry.fetch('edges').each_with_index do |neighbors, index|
      next if neighbors.empty?
      successors = neighbors.map { |id| nodes.fetch(id) }
      edges[nodes.fetch(index)] = reverse_edges ? successors.reverse : successors
    end
    base = attributes(nodes, kind, identity)
    before = JSON.generate(base.values.map { |value| normalize(value, kind) })
    graph = Lrama::Digraph.new(reverse ? nodes.reverse : nodes, edges, base)
    value = observe(graph, nodes, base, kind)
    raise 'Base attributes mutated' unless before == JSON.generate(base.values.map { |item| normalize(item, kind) })
    records << { name: entry.fetch('name'), identity: identity, reverse: reverse, reverse_edges: reverse_edges, kind: kind, value: value }
  end
end

# Observable retention and cached-result behavior; no private fields are read.
nodes = [0, 1, 2]
roots = [0]
edges = { 0 => [] }
base = { 0 => 1, 1 => 2, 2 => 4 }
graph = Lrama::Digraph.new(roots, edges, base)
roots << 1
edges[0] << 2
base[2] = 8
records << { name: 'retained-inputs', value: observe(graph, nodes, base, 'scalar') }

roots = [0]
edges = { 0 => [1] }
base = { 0 => 1, 1 => 2, 2 => 4 }
graph = Lrama::Digraph.new(roots, edges, base)
before = JSON.parse(JSON.generate(observe(graph, nodes, base, 'scalar')))
base[1] = 8
edges[2] = [0]
roots << 2
records << { name: 'cached-and-added-node', before: before, value: observe(graph, nodes, base, 'scalar') }

nodes = Array.new(3) { [] }
base = {}.compare_by_identity
edges = {}.compare_by_identity
nodes.each_with_index { |node, i| base[node] = 1 << i; edges[node] = [nodes[(i + 1) % nodes.size]] }
graph = Lrama::Digraph.new(nodes, edges, base)
nodes[1] << 42
records << { name: 'identity-key-content-edit', value: observe(graph, nodes, base, 'scalar') }

[false, true].each do |identity|
  nodes = [[], []]
  base = {}
  base.compare_by_identity if identity
  edges = {}
  edges.compare_by_identity unless identity
  nodes.each_with_index { |node, i| base[node] = 1 << i; edges[node] = [nodes[1 - i]] }
  graph = Lrama::Digraph.new(nodes, edges, base)
  records << { name: "mixed-hash-modes-#{identity}", value: observe(graph, nodes, base, 'scalar') }
end

nodes = [0, 1, 2]
base = attributes(nodes, 'array', false)
graph = Lrama::Digraph.new(nodes, { 0 => [1], 1 => [0] }, base)
before = JSON.parse(JSON.generate(observe(graph, nodes, base, 'array')))
result = graph.compute
result[0] << 9
result[2] << 8
records << { name: 'array-result-aliases', before: before, value: observe(graph, nodes, base, 'array'), base: base.values }

[10_000, 100_000].product([false, true]).each do |size, cycle|
  nodes = (0...size).to_a
  edges = nodes.each_cons(2).to_h { |from, to| [from, [to]] }
  edges[nodes.last] = [nodes.first] if cycle
  base = nodes.to_h { |node| [node, 0] }
  base[nodes.first] = 2 if cycle
  base[nodes.last] = 1
  graph = Lrama::Digraph.new(nodes, edges, base)
  result = graph.compute
  expected = cycle ? 3 : 1
  raise 'Incomplete deep result' unless result.size == size && result.values.all? { |value| value == expected }
  records << { name: 'deep', size: size, cycle: cycle, count: result.size, all_values_correct: true, complete_key_order: result.keys == nodes, repeated_same: graph.compute.equal?(result), base_endpoints: [base[nodes.first], base[nodes.last]] }
end

raise 'Incomplete Digraph observations' unless records.size == 12_778
if ARGV.include?('--receipt')
  expected = File.readlines('spec/fixtures/vendor/digraph/oracle.jsonl').map { |line| JSON.parse(line) }
  raise 'Source Digraph observations changed' unless records.map { |record| JSON.parse(JSON.generate(record)) } == expected
  puts({ version: 1, tests: [{ id: 'vendor-digraph-source', collected: records.size, executed: records.size, passed: records.size, skipped: 0 }] }.to_json)
else
  records.each { |record| puts JSON.generate(record) }
end
