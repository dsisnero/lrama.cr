require "./spec_helper"
require "./support/annotation_paths"

# Characterizations from pinned Ruby state_spec.rb and states_spec.rb.
describe "Distinct IELR annotation paths" do
  it "retains distinct matrices in arrival order without modifying existing paths or caller input" do
    fixture = AnnotationPaths::Fixture.new
    existing = fixture.entry([0])
    first = fixture.entry([1])
    second = fixture.entry([0], from: fixture.receiver)
    third = fixture.entry([0, 1])
    receiver = fixture.receiver
    receiver.annotation_list << existing
    incoming = [first, fixture.entry([0]), second, fixture.entry([1]), third]
    before = incoming.dup
    receiver.append_annotation_list(incoming).should be_true
    receiver.annotation_list.should eq([existing, first, second, third])
    existing.contribution_matrix[fixture.actions.first].should eq(Set{0})
    incoming.should eq(before)
  end

  [false, true].each do |reverse|
    it "keeps always, never and conditional contributions distinct (reverse #{reverse})" do
      fixture = AnnotationPaths::Fixture.new
      incoming = [fixture.entry(nil), fixture.entry([] of Int32), fixture.entry([0])]
      incoming.reverse! if reverse
      fixture.receiver.append_annotation_list(incoming).should be_true
      fixture.receiver.append_annotation_list(incoming.reverse).should be_false
      fixture.receiver.annotation_list.should eq(incoming)
    end
  end

  it "deduplicates equal matrices by origin ID and action contents" do
    fixture = AnnotationPaths::Fixture.new
    existing = fixture.entry([1])
    fixture.receiver.annotation_list << existing
    same_origin = AnnotationPaths::State.new(fixture.origin.id, fixture.token, [] of AnnotationPaths::Item)
    fixture.receiver.append_annotation_list([fixture.entry([1], from: same_origin, with: fixture.actions.dup)]).should be_false
    fixture.receiver.annotation_list.should eq([existing])
  end

  it "keeps different origin IDs, token objects and action objects separate" do
    fixture = AnnotationPaths::Fixture.new
    existing = fixture.entry([0])
    fixture.receiver.annotation_list << existing
    new_actions = [Lrama::State::Action::Reduce.new(fixture.next_item)] of AnnotationPaths::Action
    incoming = [fixture.entry([0], from: fixture.receiver), fixture.entry([0], on: fixture.token.dup), fixture.entry([0], with: new_actions)]
    fixture.receiver.append_annotation_list(incoming).should be_true
    fixture.receiver.annotation_list.should eq([existing] + incoming)
  end

  it "shares insertion indexes per receiving state and rebuilds for independent calls" do
    fixture = AnnotationPaths::Fixture.new
    indexes = Lrama::State::AnnotationIndexes.new
    [fixture.receiver, fixture.origin].each do |receiver|
      receiver.append_annotation_list([fixture.entry([0])], indexes).should be_true
      receiver.append_annotation_list([fixture.entry([0])], indexes).should be_false
    end
    indexes.size.should eq(2)
    existing = fixture.receiver.annotation_list.first
    existing.contribution_matrix[fixture.actions.first] = Set{1}
    fixture.receiver.append_annotation_list([fixture.entry([1])]).should be_false
    fixture.receiver.append_annotation_list([] of AnnotationPaths::Annotation).should be_false
  end

  it "keeps conflicting path dominance separate when checking compatibility" do
    fixture = AnnotationPaths::Fixture.new
    entry = fixture.competing
    fixture.receiver.annotation_list << entry
    swapped = AnnotationPaths::Annotation::ContributionMatrix.new
    entry.contribution_matrix.each { |action, bits| swapped[action] = bits == Set{0} ? Set{1} : Set{0} }
    fixture.receiver.append_annotation_list([AnnotationPaths::Annotation.new(fixture.origin, fixture.token, entry.actions, swapped)]).should be_true
    fixture.receiver.item_lookahead_set = fixture.lookaheads
    fixture.receiver.lookaheads_recomputed = true
    fixture.receiver.compatible?(fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])).should be_false
    entry.contribution_matrix[entry.actions.first].should eq(Set{0})
  end
end

describe "IELR dominance and containing kernel order" do
  it "uses the containing kernels even when the origin's order differs" do
    fixture = AnnotationPaths::Fixture.new
    entry = fixture.entry([0])
    lookaheads = fixture.lookaheads
    entry.dominant_contribution(lookaheads, [fixture.item, fixture.next_item]).should eq(fixture.actions)
    entry.dominant_contribution(lookaheads, [fixture.next_item, fixture.item]).should be_nil
    entry.contributed?(0).should be_true
    entry.contributed?(1).should be_false
    fixture.entry(nil).dominant_contribution(fixture.lookaheads([] of AnnotationPaths::Symbol), fixture.receiver.kernels).should eq(fixture.actions)
    fixture.entry([] of Int32).dominant_contribution(lookaheads, fixture.receiver.kernels).should be_nil
  end

  it "supports kernel and token positions above a machine word without adjacent membership" do
    fixture = AnnotationPaths::Fixture.new
    kernels = Array.new(131) do |index|
      rule = fixture.rule.dup
      rule.id = 1000 + index
      AnnotationPaths::Item.new(rule, 1)
    end
    entry = fixture.entry([130])
    fixture.token.number = 130
    adjacent = fixture.token.dup
    adjacent.number = 129
    lookaheads = kernels.reverse.to_h { |kernel| {kernel, [] of AnnotationPaths::Symbol} }
    lookaheads[kernels[130]] = [fixture.token]
    entry.dominant_contribution(lookaheads, kernels).should eq(fixture.actions)
    lookaheads[kernels[130]] = [adjacent]
    lookaheads[kernels[129]] = [fixture.token]
    entry.dominant_contribution(lookaheads, kernels).should be_nil
    entry.contributed?(130).should be_true
    entry.contributed?(129).should be_false
  end

  it "caches stored contributions and invalidates on lookahead assignment" do
    fixture = AnnotationPaths::Fixture.new
    entry = fixture.competing
    fixture.receiver.annotation_list << entry
    current = fixture.lookaheads
    incoming = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
    fixture.receiver.item_lookahead_set = current
    fixture.receiver.lookaheads_recomputed = true
    2.times { fixture.receiver.compatible?(incoming).should be_false }
    entry.evaluations.count(current.object_id).should eq(1)
    entry.evaluations.count(incoming.object_id).should eq(2)
    replacement = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token, fixture.rule.rhs!.last])
    fixture.receiver.item_lookahead_set = replacement
    fixture.receiver.compatible?(incoming).should be_true
    entry.evaluations.count(replacement.object_id).should eq(1)
    entry.kernel_orders.each { |kernels| kernels.same?(fixture.receiver.kernels).should be_true }
  end

  it "skips dominance for unrecomputed and equal lookaheads" do
    fixture = AnnotationPaths::Fixture.new
    entry = fixture.competing
    fixture.receiver.annotation_list << entry
    fixture.receiver.item_lookahead_set = fixture.lookaheads
    fixture.receiver.compatible?(fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])).should be_true
    fixture.receiver.lookaheads_recomputed = true
    fixture.receiver.compatible?(fixture.lookaheads).should be_true
    entry.evaluations.should be_empty
  end

  it "caches nil stored contributions and skips incoming evaluation" do
    fixture = AnnotationPaths::Fixture.new
    entry = fixture.competing
    fixture.receiver.annotation_list << entry
    empty = fixture.lookaheads([] of AnnotationPaths::Symbol)
    fixture.receiver.item_lookahead_set = empty
    fixture.receiver.lookaheads_recomputed = true
    2.times { fixture.receiver.compatible?(fixture.lookaheads).should be_true }
    entry.evaluations.should eq([empty.object_id])
  end

  it "shares incoming nil contributions across isocores" do
    fixture = AnnotationPaths::Fixture.new
    entry = fixture.competing
    fixture.receiver.annotation_list << entry
    fixture.receiver.item_lookahead_set = fixture.lookaheads
    fixture.receiver.lookaheads_recomputed = true
    split = AnnotationPaths::State.new(2, fixture.token, fixture.receiver.kernels)
    split.lalr_isocore = fixture.receiver
    split.lookaheads_recomputed = true
    split.item_lookahead_set = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
    incoming = fixture.lookaheads([] of AnnotationPaths::Symbol)
    cache = Lrama::State::DominantContributions.new
    fixture.receiver.compatible?(incoming, cache).should be_true
    split.compatible?(incoming, cache).should be_true
    cache.has_key?(entry).should be_true
    cache[entry].should be_nil
    entry.evaluations.count(incoming.object_id).should eq(1)
  end

  it "unions filter tokens without duplicates and shares isocore filters" do
    fixture = AnnotationPaths::Fixture.new
    receiver = fixture.receiver
    receiver.annotation_list.concat([fixture.entry([1]), fixture.entry(nil), fixture.entry([0], on: fixture.rule.rhs!.last), fixture.entry([0]), fixture.entry([0])])
    receiver.lookahead_set_filters.should eq(fixture.lookaheads([fixture.token, fixture.rule.rhs!.last], [fixture.token]))
    split = AnnotationPaths::State.new(2, fixture.token, receiver.kernels)
    split.lalr_isocore = receiver
    split.lookahead_set_filters.same?(receiver.lookahead_set_filters).should be_true
  end

  it "skips both first and later kernel lookahead work when filters are empty" do
    fixture = AnnotationPaths::Fixture.new
    successor = AnnotationPaths::State.new(2, fixture.token, [fixture.next_item, fixture.last_item])
    # There is no goto or later predecessor kernel; either computation would fail.
    fixture.origin.propagate_lookaheads(successor).should eq({fixture.next_item => [] of AnnotationPaths::Symbol, fixture.last_item => [] of AnnotationPaths::Symbol})
  end
end

describe "IELR predecessor annotation propagation" do
  it "translates contributions to the predecessor's kernel order" do
    fixture = AnnotationPaths::Fixture.new
    current, _ = fixture.propagation
    predecessor = AnnotationPaths::State.new(0, fixture.token, [fixture.next_item, fixture.item])
    predecessor.lane_items[current] = [{fixture.item, fixture.next_item}, {fixture.next_item, fixture.last_item}]
    predecessor.item_lookahead_set = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
    current.annotation_list << fixture.entry([1])
    current.annotate_predecessor(predecessor).should be_true
    predecessor.annotation_list.first.contribution_matrix[fixture.actions.first].should eq(Set{0})
  end

  it "propagates enclosing kernels outside the transition lane" do
    fixture = AnnotationPaths::Fixture.new
    current, _ = fixture.propagation
    predecessor = AnnotationPaths::State.new(0, fixture.token, [fixture.last_item, fixture.next_item])
    predecessor.lane_items[current] = [{fixture.item, fixture.next_item}]
    predecessor.lhs_inputs[{fixture.lhs, fixture.token}] = {fixture.last_item => true, fixture.next_item => true}
    current.annotation_list << fixture.entry([0])
    current.annotate_predecessor(predecessor).should be_true
    predecessor.annotation_list.first.contribution_matrix[fixture.actions.first].should eq(Set{0, 1})
  end

  it "propagates first-position lhs and later-position lookahead contributions independently" do
    fixture = AnnotationPaths::Fixture.new
    current, predecessor = fixture.propagation
    predecessor.lhs_inputs[{fixture.lhs, fixture.token}] = {fixture.item => true}
    current.annotation_list.concat([fixture.entry([0, 1]), fixture.entry([1], from: current)])
    current.annotate_predecessor(predecessor).should be_true
    predecessor.annotation_list.map { |entry| entry.contribution_matrix[fixture.actions.first] }.should eq([Set{0, 1}, Set{1}])
    predecessor.annotation_list.map(&.state.id).should eq([fixture.origin.id, current.id])
  end

  it "propagates only supplied annotations" do
    fixture = AnnotationPaths::Fixture.new
    current, predecessor = fixture.propagation
    changed = fixture.entry([1], from: current)
    current.annotation_list.concat([fixture.entry([1]), changed])
    current.annotate_predecessor(predecessor, [changed]).should be_true
    predecessor.annotation_list.map(&.state.id).should eq([current.id])
  end

  it "shares unconditional checks across actions and refreshes per token and call" do
    fixture = AnnotationPaths::Fixture.new
    current, predecessor = fixture.propagation
    first = fixture.actions.first
    second = Lrama::State::Action::Reduce.new(fixture.last_item)
    actions = [first, second] of AnnotationPaths::Action
    matrix = {first => Set{0}, second => Set{0}} of AnnotationPaths::Action => Lrama::Bitmap::Bitmap?
    current.annotation_list << AnnotationPaths::Annotation.new(fixture.origin, fixture.token, actions, matrix)
    predecessor.lhs_inputs[{fixture.lhs, fixture.token}] = {} of AnnotationPaths::Item => Bool
    current.annotate_predecessor(predecessor).should be_false
    predecessor.lhs_calls.should eq([{fixture.lhs, fixture.token}])
    other = fixture.rule.rhs!.last
    predecessor.lhs_inputs[{fixture.lhs, other}] = {fixture.item => true}
    current.annotation_list << fixture.entry([0], on: other)
    current.annotate_predecessor(predecessor).should be_true
    predecessor.annotation_list.map(&.token).should eq([other])
    predecessor.lhs_inputs[{fixture.lhs, fixture.token}][fixture.item] = true
    current.annotate_predecessor(predecessor).should be_true
    predecessor.annotation_list.map(&.token).should eq([other, fixture.token])
  end

  it "does not check noncontributing first-position kernels" do
    fixture = AnnotationPaths::Fixture.new
    current, predecessor = fixture.propagation
    current.annotation_list << fixture.entry([1])
    current.annotate_predecessor(predecessor).should be_true
    predecessor.lhs_calls.should be_empty
  end

  it "stops always/never-only paths and keeps empty contributions empty when another action propagates" do
    fixture = AnnotationPaths::Fixture.new
    current, predecessor = fixture.propagation
    first = fixture.actions.first
    second = Lrama::State::Action::Reduce.new(fixture.last_item)
    actions = [first, second] of AnnotationPaths::Action
    current.annotation_list << AnnotationPaths::Annotation.new(fixture.origin, fixture.token, actions, {first => nil, second => Set{1}} of AnnotationPaths::Action => Lrama::Bitmap::Bitmap?)
    predecessor.item_lookahead_set = fixture.lookaheads([] of AnnotationPaths::Symbol)
    current.annotate_predecessor(predecessor).should be_false
    predecessor.item_lookahead_set = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
    current.annotation_list.clear
    current.annotation_list << AnnotationPaths::Annotation.new(fixture.origin, fixture.token, actions, {first => Set(Int32).new, second => Set{1}} of AnnotationPaths::Action => Lrama::Bitmap::Bitmap?)
    predecessor.annotation_list << AnnotationPaths::Annotation.new(fixture.origin, fixture.token, actions, {first => Set(Int32).new, second => Set(Int32).new} of AnnotationPaths::Action => Lrama::Bitmap::Bitmap?)
    current.annotate_predecessor(predecessor).should be_true
    predecessor.annotation_list.map { |entry| entry.contribution_matrix[first] }.should eq([Set(Int32).new, Set(Int32).new])
    predecessor.annotation_list.map { |entry| entry.contribution_matrix[second] }.should eq([Set(Int32).new, Set{1}])
  end
end

describe "IELR manifestation and conflict dominance" do
  it "stores completed matching kernels by index and keeps shifts unconditional" do
    fixture = AnnotationPaths::Fixture.new
    equivalent_rule = fixture.rule.dup
    equivalent_rule.id = 101
    equivalent = AnnotationPaths::Item.new(equivalent_rule, 2)
    current = AnnotationPaths::State.new(3, fixture.token, [fixture.next_item, fixture.last_item, equivalent])
    shift = Lrama::State::Action::Shift.new(current, fixture.token, [] of AnnotationPaths::Item, fixture.origin)
    reduce = Lrama::State::Action::Reduce.new(fixture.last_item)
    current.inadequacies = {fixture.token => [shift, reduce] of AnnotationPaths::Action}
    current.annotate_manifestation
    matrix = current.annotation_list.first.contribution_matrix
    matrix[shift].should be_nil
    matrix[reduce].should eq(Set{1, 2})
  end

  it "copies empty-reduction lhs contributions without altering the cached map" do
    fixture = AnnotationPaths::Fixture.new
    rule = fixture.rule.dup
    rule.rhs = [] of AnnotationPaths::Symbol
    reduce = Lrama::State::Action::Reduce.new(AnnotationPaths::Item.new(rule, 0))
    current = fixture.receiver
    current.inadequacies = {fixture.token => [reduce] of AnnotationPaths::Action}
    contributions = {fixture.item => false}
    current.lhs_inputs[{fixture.lhs, fixture.token}] = contributions
    current.annotate_manifestation
    first = current.annotation_list.first
    current.append_annotation_list([fixture.entry([0], from: current, with: [reduce] of AnnotationPaths::Action)]).should be_true
    first.contribution_matrix[reduce].should eq(Set(Int32).new)
    contributions.should eq({fixture.item => false})
  end

  it "keeps an empty nonassoc dominant action list distinct from no contributing actions" do
    _, states = ConflictCountCases.build("%nonassoc '+'\n%%\nexpr: expr '+' expr | 'n';\n")
    current = states.states.find(&.has_conflicts?) || states.states.find { |state| !state.resolved_conflicts.empty? } || raise "Missing conflict state"
    current.annotate_manifestation
    entry = current.annotation_list.find { |candidate| candidate.token.name == "'+'" } || raise "Missing annotation"
    lookaheads = current.kernels.to_h { |kernel| {kernel, [entry.token]} }
    entry.dominant_contribution(lookaheads, current.kernels).should eq([] of AnnotationPaths::Action)
    # A different candidate with no shift has no contributing action at all.
    fixture = AnnotationPaths::Fixture.new
    fixture.entry([] of Int32).dominant_contribution(fixture.lookaheads, fixture.receiver.kernels).should be_nil
    current.item_lookahead_set = lookaheads
    current.lookaheads_recomputed = true
    empty = current.kernels.to_h { |kernel| {kernel, [] of AnnotationPaths::Symbol} }
    2.times { current.compatible?(empty).should be_false }
  end
end

describe "IELR propagation work queues" do
  [false, true].each do |unconditional|
    it "retries only changed and new matrices for every predecessor (unconditional #{unconditional})" do
      fixture = AnnotationPaths::Fixture.new
      source = AnnotationPaths::PropagationState.new(0, fixture.token, [] of AnnotationPaths::Item)
      updater = AnnotationPaths::PropagationState.new(1, fixture.token, [] of AnnotationPaths::Item)
      first = AnnotationPaths::PropagationState.new(2, fixture.token, [] of AnnotationPaths::Item)
      second = AnnotationPaths::PropagationState.new(3, fixture.token, [] of AnnotationPaths::Item)
      unchanged = fixture.entry([0], from: source)
      changed = fixture.entry([0], from: updater)
      added = fixture.entry([1], from: first)
      source.annotation_list.concat([unchanged, changed])
      updater.annotation_list << fixture.entry([1], from: updater)
      source.append_predecessor(first)
      source.append_predecessor(second)
      updater.append_predecessor(source)
      propagated = [] of Tuple(Int32, Array(Int32))
      source.callback = ->(predecessor : Lrama::State, entries : Array(AnnotationPaths::Annotation), _indexes : Lrama::State::AnnotationIndexes) do
        propagated << {predecessor.id, entries.map(&.state.id)}
        false
      end
      updater.callback = ->(_predecessor : Lrama::State, _entries : Array(AnnotationPaths::Annotation), _indexes : Lrama::State::AnnotationIndexes) do
        if unconditional
          changed.contribution_matrix[fixture.actions.first] = nil
        else
          (changed.contribution_matrix[fixture.actions.first] || raise "Missing contributions") << 1
        end
        source.annotation_list << added
        true
      end
      engine = AnnotationPaths::Engine.new(fixture.grammar)
      engine.states.concat([source, updater, first, second])
      engine.annotations
      propagated.should eq([{2, [0, 1]}, {3, [0, 1]}, {2, [1, 2]}, {3, [1, 2]}])
    end
  end

  it "keeps self-loop changes pending and scopes insertion indexes to each pass" do
    fixture = AnnotationPaths::Fixture.new
    source = AnnotationPaths::PropagationState.new(0, fixture.token, [] of AnnotationPaths::Item)
    unchanged = fixture.entry([0], from: source)
    changed = fixture.entry([0], from: fixture.origin)
    source.annotation_list.concat([unchanged, changed])
    source.append_predecessor(source)
    propagated = [] of Array(Int32)
    seen_indexes = [] of Lrama::State::AnnotationIndexes
    source.callback = ->(_predecessor : Lrama::State, entries : Array(AnnotationPaths::Annotation), indexes : Lrama::State::AnnotationIndexes) do
      propagated << entries.map(&.state.id)
      seen_indexes << indexes
      bits = changed.contribution_matrix[fixture.actions.first] || raise "Missing contributions"
      bits.add?(1)
    end
    engine = AnnotationPaths::Engine.new(fixture.grammar)
    engine.states << source
    engine.annotations
    propagated.should eq([[0, 1], [1]])
    seen_indexes[0].same?(seen_indexes[1]).should be_true
    engine.annotations
    seen_indexes[2].same?(seen_indexes[0]).should be_false
  end
end

describe "IELR split compatibility integration" do
  it "repropagates through processed successors and stops at the first unprocessed successor" do
    grammar, _ = ConflictCountCases.build("%%\nstart: 'a' 'b' | 'a' 'c' | 'a' 'd';\n")
    engine = AnnotationPaths::Engine.new(grammar)
    engine.compute
    current = engine.states.first.term_transitions.first.to_state
    first, second, third = current.transitions.map(&.to_state)
    first.lookaheads_recomputed = true
    second.lookaheads_recomputed = false
    third.lookaheads_recomputed = true
    token = grammar.rules[1].rhs!.last
    other = grammar.rules.last.rhs!.last
    original = current.kernels.to_h { |kernel| {kernel, [token]} }
    incoming = current.kernels.to_h { |kernel| {kernel, [token, other]} }
    current.item_lookahead_set = original
    engine.observe_only = true
    engine.merge(current, incoming)
    engine.visited.should eq([first.id])
    current.item_lookahead_set.values.each(&.should(eq([token, other])))
    original.values.each(&.should(eq([token])))
    engine.visited.clear
    stored = current.item_lookahead_set
    engine.merge(current, incoming)
    current.item_lookahead_set.same?(stored).should be_true
    engine.visited.should be_empty
  end

  it "initializes empty lookaheads once for states without annotations" do
    fixture = AnnotationPaths::Fixture.new
    engine = AnnotationPaths::Engine.new(fixture.grammar)
    engine.compute
    predecessor = engine.states.first.term_transitions.first.to_state
    transition = predecessor.transitions.first
    successor = transition.to_state
    successor.item_lookahead_set = successor.kernels.to_h { |kernel| {kernel, [fixture.token]} }
    engine.compute_one(predecessor, transition, successor)
    stored = successor.item_lookahead_set
    engine.compute_one(predecessor, transition, successor)
    successor.lookaheads_recomputed?.should be_true
    stored.values.each(&.should(be_empty))
    successor.item_lookahead_set.same?(stored).should be_true
  end
end

describe "IELR cache reuse during insertion and splitting" do
  it "indexes existing annotation keys only once within a shared insertion pass" do
    fixture = AnnotationPaths::Fixture.new
    existing = fixture.competing
    fixture.receiver.annotation_list << existing
    indexes = Lrama::State::AnnotationIndexes.new
    3.times { fixture.receiver.append_annotation_list([] of AnnotationPaths::Annotation, indexes).should be_false }
    3.times do |pass|
      incoming = AnnotationPaths::Annotation.new(existing.state, existing.token, existing.actions, existing.contribution_matrix.dup)
      before = existing.matrix_reads
      fixture.receiver.append_annotation_list([incoming], indexes).should be_false
      (existing.matrix_reads - before).should eq(pass == 0 ? 1 : 0)
    end
  end

  it "evaluates incoming dominance only once while choosing an existing split isocore" do
    fixture = AnnotationPaths::Fixture.new
    receiver = fixture.receiver
    entry = fixture.competing
    receiver.annotation_list << entry
    current = fixture.lookaheads
    receiver.item_lookahead_set = current
    receiver.lookaheads_recomputed = true
    split = AnnotationPaths::State.new(2, fixture.token, receiver.kernels)
    split.lalr_isocore = receiver
    replacement = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token, fixture.rule.rhs!.last])
    split.item_lookahead_set = replacement
    split.lookaheads_recomputed = true
    receiver.ielr_isocores << split
    split.ielr_isocores = receiver.ielr_isocores
    predecessor = AnnotationPaths::PropagatingState.new(3, fixture.token, [] of AnnotationPaths::Item)
    incoming = fixture.lookaheads([] of AnnotationPaths::Symbol, [fixture.token])
    predecessor.incoming = incoming
    transition = Lrama::State::Action::Shift.new(predecessor, fixture.token, receiver.kernels, receiver)
    predecessor._transitions = [{fixture.token, receiver.kernels}]
    predecessor.set_items_to_state(receiver.kernels, receiver)
    engine = AnnotationPaths::Engine.new(fixture.grammar)
    engine.compute_one(predecessor, transition, receiver)
    predecessor.items_to_state[receiver.kernels].same?(split).should be_true
    [current, replacement, incoming].each { |lookaheads| entry.evaluations.count(lookaheads.object_id).should eq(1) }
  end
end
