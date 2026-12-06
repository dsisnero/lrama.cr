require "json"
require_relative "../../lrama/lib/lrama"

module AnnotationPaths
  class State < Lrama::State
    attr_reader :lhs_inputs
    def initialize(*args)
      super
      @lhs_inputs = {}
    end
    def lhs_contributions(symbol, token)
      @lhs_inputs.fetch([symbol, token]) { super }
    end
  end

  class CountingAnnotation < Lrama::State::InadequacyAnnotation
    attr_reader :evaluations
    def initialize(*args)
      super
      @evaluations = []
    end
    def dominant_contribution(lookaheads, kernels)
      @evaluations << lookaheads.object_id
      super
    end
  end

  class Fixture
    attr_reader :grammar, :rule, :token, :item, :next_item, :last_item, :receiver, :origin, :actions
    def initialize
      @grammar, = AnnotationPaths.build("%%\nstart: 'a' 'b';\n", "lalr")
      @rule = grammar.rules.last
      @token = rule.rhs.first
      @item = Lrama::State::Item.new(rule: rule, position: 0)
      @next_item = item.new_by_next_position
      @last_item = next_item.new_by_next_position
      @receiver = State.new(0, token, [item, next_item])
      @origin = State.new(1, token, [])
      @actions = [Lrama::State::Action::Reduce.new(next_item)]
    end
    def entry(positions, from: origin, on: token, with: actions)
      Lrama::State::InadequacyAnnotation.new(from, on, with, { with.first => positions && Lrama::Bitmap.from_array(positions) })
    end
    def competing
      all_actions = [actions.first, Lrama::State::Action::Reduce.new(item)]
      CountingAnnotation.new(origin, token, all_actions, { all_actions[0] => 1, all_actions[1] => 2 })
    end
    def lookaheads(first = [token], second = [])
      { item => Lrama::Bitmap.from_array(first.map(&:number)), next_item => Lrama::Bitmap.from_array(second.map(&:number)) }
    end
    def propagation
      current = State.new(2, token, [next_item, last_item])
      receiver.lane_items[current] = [[item, next_item], [next_item, last_item]]
      receiver.item_lookahead_set = lookaheads([], [token])
      [current, receiver]
    end
    def lhs
      rule.lhs
    end
  end

  def self.build(text, mode)
    grammar = Lrama::Parser.new("%define lr.type #{mode}\n#{text}", "annotation_paths.y").parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
    states.compute
    states.compute_ielr if mode == "ielr"
    [grammar, states]
  end
end

module AnnotationObservations
  def self.action_key(action)
    if action.is_a?(Lrama::State::Action::Shift)
      ["shift", action.next_sym.number]
    else
      ["reduce", action.rule.id, action.item.position]
    end
  end
  def self.entries(entries)
    entries.map do |entry|
      [entry.state.id, entry.token.number, entry.actions.map { |action| action_key(action) }, entry.contribution_matrix.map { |action, bits| [action_key(action), bits && Lrama::Bitmap.to_array(bits)] }]
    end
  end
end

[[nil, [], [0]], [[0], [1], [0], [0, 1], [1]], [[130], [129], [130]]].each_with_index do |positions, index|
  fixture = AnnotationPaths::Fixture.new
  incoming = positions.map { |bits| fixture.entry(bits) }
  before = incoming.dup
  flags = [fixture.receiver.append_annotation_list(incoming), fixture.receiver.append_annotation_list(incoming.reverse)]
  puts ["append", index, flags, incoming == before, AnnotationObservations.entries(fixture.receiver.annotation_list)].to_json
end

fixture = AnnotationPaths::Fixture.new
indexes = {}
flags = [fixture.receiver, fixture.origin].map do |receiver|
  [receiver.append_annotation_list([fixture.entry([0])], indexes), receiver.append_annotation_list([fixture.entry([0])], indexes)]
end
fixture.receiver.annotation_list.first.contribution_matrix[fixture.actions.first] = 2
puts ["indexes", flags, indexes.size, fixture.receiver.append_annotation_list([fixture.entry([1])]), AnnotationObservations.entries(fixture.receiver.annotation_list)].to_json

fixture = AnnotationPaths::Fixture.new
receiver = fixture.receiver
same_origin = AnnotationPaths::State.new(fixture.origin.id, fixture.token, [])
first = fixture.entry([0])
receiver.annotation_list << first
flags = [receiver.append_annotation_list([fixture.entry([0], from: same_origin, with: fixture.actions.dup)]), receiver.append_annotation_list([fixture.entry([0], from: receiver), fixture.entry([0], on: fixture.token.dup), fixture.entry([0], with: [Lrama::State::Action::Reduce.new(fixture.next_item)])])]
puts ["identity", flags, AnnotationObservations.entries(receiver.annotation_list)].to_json

fixture = AnnotationPaths::Fixture.new
entry = fixture.competing
fixture.receiver.annotation_list << entry
current = fixture.lookaheads
incoming = fixture.lookaheads([], [fixture.token])
fixture.receiver.item_lookahead_set = current
flags = [fixture.receiver.is_compatible?(incoming)]
fixture.receiver.lookaheads_recomputed = true
flags << fixture.receiver.is_compatible?(current.dup)
2.times { flags << fixture.receiver.is_compatible?(incoming) }
replacement = fixture.lookaheads([], [fixture.token, fixture.rule.rhs.last])
fixture.receiver.item_lookahead_set = replacement
flags << fixture.receiver.is_compatible?(incoming)
puts ["cache", flags, [current, incoming, replacement].map { |lookaheads| entry.evaluations.count(lookaheads.object_id) }].to_json

fixture = AnnotationPaths::Fixture.new
entry = fixture.competing
fixture.receiver.annotation_list << entry
current = fixture.lookaheads
fixture.receiver.item_lookahead_set = current
fixture.receiver.lookaheads_recomputed = true
split = AnnotationPaths::State.new(2, fixture.token, fixture.receiver.kernels)
split.lalr_isocore = fixture.receiver
split.lookaheads_recomputed = true
split.item_lookahead_set = fixture.lookaheads([], [fixture.token])
empty = fixture.lookaheads([])
cache = {}
flags = [fixture.receiver.is_compatible?(empty, cache), split.is_compatible?(empty, cache)]
fixture.receiver.item_lookahead_set = empty
2.times { flags << fixture.receiver.is_compatible?(current) }
puts ["nil-cache", flags, cache.key?(entry), cache[entry].nil?, entry.evaluations.count(empty.object_id), entry.evaluations.size].to_json

fixture = AnnotationPaths::Fixture.new
entry = fixture.competing
fixture.receiver.annotation_list << entry
matrix = entry.contribution_matrix.transform_values { |bits| bits == 1 ? 2 : 1 }
fixture.receiver.append_annotation_list([Lrama::State::InadequacyAnnotation.new(fixture.origin, fixture.token, entry.actions, matrix)])
fixture.receiver.item_lookahead_set = fixture.lookaheads
fixture.receiver.lookaheads_recomputed = true
puts ["paths-compatible", fixture.receiver.is_compatible?(fixture.lookaheads([], [fixture.token])), AnnotationObservations.entries(fixture.receiver.annotation_list)].to_json

fixture = AnnotationPaths::Fixture.new
entry = fixture.entry([0])
puts ["kernel-order", [[fixture.item, fixture.next_item], [fixture.next_item, fixture.item]].map { |kernels| entry.dominant_contribution(fixture.lookaheads, kernels)&.map { |action| AnnotationObservations.action_key(action) } }].to_json

fixture = AnnotationPaths::Fixture.new
kernels = Array.new(131) do |index|
  rule = fixture.rule.dup
  rule.id = 1000 + index
  Lrama::State::Item.new(rule: rule, position: 1)
end
entry = fixture.entry([130])
lookaheads = kernels.reverse.to_h { |kernel| [kernel, 0] }
lookaheads[kernels[130]] = Lrama::Bitmap.from_integer(fixture.token.number)
first = entry.dominant_contribution(lookaheads, kernels)
lookaheads[kernels[130]] = 0
lookaheads[kernels[129]] = Lrama::Bitmap.from_integer(fixture.token.number)
puts ["high-kernel", first&.size, entry.dominant_contribution(lookaheads, kernels)&.size, [129, 130].map { |index| entry.contributed?(index) }].to_json

["later", "reordered", "outside", "lhs", "subset", "stop"].each do |mode|
  fixture = AnnotationPaths::Fixture.new
  current, predecessor = fixture.propagation
  if mode == "reordered"
    predecessor = AnnotationPaths::State.new(0, fixture.token, [fixture.next_item, fixture.item])
    predecessor.lane_items[current] = [[fixture.item, fixture.next_item], [fixture.next_item, fixture.last_item]]
    predecessor.item_lookahead_set = fixture.lookaheads([], [fixture.token])
  elsif mode == "outside"
    predecessor = AnnotationPaths::State.new(0, fixture.token, [fixture.last_item, fixture.next_item])
    predecessor.lane_items[current] = [[fixture.item, fixture.next_item]]
    predecessor.lhs_inputs[[fixture.lhs, fixture.token]] = { fixture.last_item => true, fixture.next_item => true }
  elsif mode == "lhs"
    predecessor.lhs_inputs[[fixture.lhs, fixture.token]] = { fixture.item => true }
  elsif mode == "stop"
    predecessor.item_lookahead_set = fixture.lookaheads([])
  end
  current.annotation_list << fixture.entry(mode == "outside" ? [0] : mode == "lhs" ? [0, 1] : [1])
  current.annotation_list << fixture.entry([1], from: current)
  selected = mode == "subset" ? [current.annotation_list.last] : current.annotation_list
  flags = [current.annotate_predecessor(predecessor, selected), current.annotate_predecessor(predecessor, selected)]
  puts ["propagate", mode, flags, AnnotationObservations.entries(predecessor.annotation_list)].to_json
end

JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).each do |entry|
  _, states = AnnotationPaths.build(entry["text"], "ielr")
  rows = states.states.map do |state|
    [state.id, state.kernels.map { |item| [item.rule.id, item.position] },
     state.transitions.map { |transition| [transition.next_sym.number, transition.to_state.id] },
     state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number), reduce.selected_look_ahead.map(&:number)] },
     AnnotationObservations.entries(state.annotation_list),
     state.lookahead_set_filters.map { |item, bits| [[item.rule.id, item.position], Lrama::Bitmap.to_array(bits)] }]
  end
  puts ["graph", entry["name"], states.sr_conflicts_count, states.rr_conflicts_count, rows].to_json
end
