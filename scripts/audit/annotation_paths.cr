require "../../spec/support/annotation_paths"

module AnnotationObservations
  def self.action_key(action : AnnotationPaths::Action)
    case action
    when Lrama::State::Action::Shift
      {"shift", action.next_sym.number}
    when Lrama::State::Action::Reduce
      {"reduce", action.rule.id, action.item.position}
    end
  end

  def self.entries(entries : Array(AnnotationPaths::Annotation))
    entries.map do |entry|
      [entry.state.id, entry.token.number, entry.actions.map { |action| action_key(action) }, entry.contribution_matrix.map { |action, bits| [action_key(action), bits.try { |value| Lrama::Bitmap.to_array(value) }] }]
    end
  end
end

[[nil, [] of Int32, [0]], [[0], [1], [0], [0, 1], [1]], [[130], [129], [130]]].each_with_index do |positions, index|
  fixture = AnnotationPaths::Fixture.new
  incoming = positions.map { |bits| fixture.entry(bits) }
  before = incoming.dup
  flags = [fixture.receiver.append_annotation_list(incoming), fixture.receiver.append_annotation_list(incoming.reverse)]
  puts ["append", index, flags, incoming == before, AnnotationObservations.entries(fixture.receiver.annotation_list)].to_json
end

fixture = AnnotationPaths::Fixture.new
indexes = Lrama::State::AnnotationIndexes.new
flags = [fixture.receiver, fixture.origin].map do |receiver|
  [receiver.append_annotation_list([fixture.entry([0])], indexes), receiver.append_annotation_list([fixture.entry([0])], indexes)]
end
fixture.receiver.annotation_list.first.contribution_matrix[fixture.actions.first] = Set{1}
puts ["indexes", flags, indexes.size, fixture.receiver.append_annotation_list([fixture.entry([1])]), AnnotationObservations.entries(fixture.receiver.annotation_list)].to_json

fixture = AnnotationPaths::Fixture.new
receiver = fixture.receiver
same_origin = AnnotationPaths::State.new(fixture.origin.id, fixture.token, [] of AnnotationPaths::Item)
first = fixture.entry([0])
receiver.annotation_list << first
flags = [receiver.append_annotation_list([fixture.entry([0], from: same_origin, with: fixture.actions.dup)]), receiver.append_annotation_list([fixture.entry([0], from: receiver), fixture.entry([0], on: fixture.token.dup), fixture.entry([0], with: [Lrama::State::Action::Reduce.new(fixture.next_item)] of AnnotationPaths::Action)])]
puts ["identity", flags, AnnotationObservations.entries(receiver.annotation_list)].to_json

fixture = AnnotationPaths::Fixture.new
entry = fixture.competing
fixture.receiver.annotation_list << entry
current = fixture.lookaheads
incoming = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
fixture.receiver.item_lookahead_set = current
flags = [fixture.receiver.compatible?(incoming)]
fixture.receiver.lookaheads_recomputed = true
flags << fixture.receiver.compatible?(current.dup)
2.times { flags << fixture.receiver.compatible?(incoming) }
replacement = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token, fixture.rule.rhs!.last])
fixture.receiver.item_lookahead_set = replacement
flags << fixture.receiver.compatible?(incoming)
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
split.item_lookahead_set = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
empty = fixture.lookaheads([] of AnnotationPaths::Symbol)
cache = Lrama::State::DominantContributions.new
flags = [fixture.receiver.compatible?(empty, cache), split.compatible?(empty, cache)]
fixture.receiver.item_lookahead_set = empty
2.times { flags << fixture.receiver.compatible?(current) }
puts ["nil-cache", flags, cache.has_key?(entry), cache[entry].nil?, entry.evaluations.count(empty.object_id), entry.evaluations.size].to_json

fixture = AnnotationPaths::Fixture.new
entry = fixture.competing
fixture.receiver.annotation_list << entry
matrix = AnnotationPaths::Annotation::ContributionMatrix.new
entry.contribution_matrix.each { |action, bits| matrix[action] = bits == Set{0} ? Set{1} : Set{0} }
fixture.receiver.append_annotation_list([AnnotationPaths::Annotation.new(fixture.origin, fixture.token, entry.actions, matrix)])
fixture.receiver.item_lookahead_set = fixture.lookaheads
fixture.receiver.lookaheads_recomputed = true
puts ["paths-compatible", fixture.receiver.compatible?(fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])), AnnotationObservations.entries(fixture.receiver.annotation_list)].to_json

fixture = AnnotationPaths::Fixture.new
entry = fixture.entry([0])
puts ["kernel-order", [[fixture.item, fixture.next_item], [fixture.next_item, fixture.item]].map { |kernels| entry.dominant_contribution(fixture.lookaheads, kernels).try { |actions| actions.map { |action| AnnotationObservations.action_key(action) } } }].to_json

fixture = AnnotationPaths::Fixture.new
kernels = Array.new(131) do |index|
  rule = fixture.rule.dup
  rule.id = 1000 + index
  AnnotationPaths::Item.new(rule, 1)
end
entry = fixture.entry([130])
lookaheads = kernels.reverse.to_h { |kernel| {kernel, [] of AnnotationPaths::Symbol} }
lookaheads[kernels[130]] = [fixture.token]
first = entry.dominant_contribution(lookaheads, kernels)
lookaheads[kernels[130]] = [] of AnnotationPaths::Symbol
lookaheads[kernels[129]] = [fixture.token]
puts ["high-kernel", first.try(&.size), entry.dominant_contribution(lookaheads, kernels).try(&.size), [129, 130].map { |index| entry.contributed?(index) }].to_json

["later", "reordered", "outside", "lhs", "subset", "stop"].each do |mode|
  fixture = AnnotationPaths::Fixture.new
  current, predecessor = fixture.propagation
  if mode == "reordered"
    predecessor = AnnotationPaths::State.new(0, fixture.token, [fixture.next_item, fixture.item])
    predecessor.lane_items[current] = [{fixture.item, fixture.next_item}, {fixture.next_item, fixture.last_item}]
    predecessor.item_lookahead_set = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
  elsif mode == "outside"
    predecessor = AnnotationPaths::State.new(0, fixture.token, [fixture.last_item, fixture.next_item])
    predecessor.lane_items[current] = [{fixture.item, fixture.next_item}]
    predecessor.lhs_inputs[{fixture.lhs, fixture.token}] = {fixture.last_item => true, fixture.next_item => true}
  elsif mode == "lhs"
    predecessor.lhs_inputs[{fixture.lhs, fixture.token}] = {fixture.item => true}
  elsif mode == "stop"
    predecessor.item_lookahead_set = fixture.lookaheads([] of AnnotationPaths::Symbol)
  end
  current.annotation_list << fixture.entry(mode == "outside" ? [0] : mode == "lhs" ? [0, 1] : [1])
  current.annotation_list << fixture.entry([1], from: current)
  selected = mode == "subset" ? [current.annotation_list.last] : current.annotation_list
  flags = [current.annotate_predecessor(predecessor, selected), current.annotate_predecessor(predecessor, selected)]
  puts ["propagate", mode, flags, AnnotationObservations.entries(predecessor.annotation_list)].to_json
end

JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).as_a.each do |fixture_case|
  _, states = ConflictCountCases.build(fixture_case["text"].as_s, "ielr")
  rows = states.states.map do |state|
    [state.id, state.kernels.map { |item| [item.rule.id, item.position] },
     state.transitions.map { |transition| [transition.next_sym.number, transition.to_state.id] },
     state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.number)), reduce.selected_look_ahead.map(&.number)] },
     AnnotationObservations.entries(state.annotation_list),
     state.lookahead_set_filters.map { |item, tokens| [[item.rule.id, item.position], tokens.map(&.number)] }]
  end
  puts ["graph", fixture_case["name"].as_s, states.sr_conflicts_count, states.rr_conflicts_count, rows].to_json
end
