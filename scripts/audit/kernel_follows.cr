require "../../spec/support/kernel_follows"

module KernelFollowObservations
  def self.key(goto)
    [goto.from_state.id, goto.next_sym.number]
  end
end

cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")).as_a + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).as_a + JSON.parse(File.read("spec/fixtures/kernel_follows/cases.json")).as_a
cases << JSON.parse({"name" => "132-kernels", "text" => KernelFollows.high_text}.to_json)
cases.each do |entry|
  _, engine = KernelFollows.build(entry["text"].as_s)
  base = engine.base_bitmaps
  relation = engine.internal_relation
  engine.compute_membership
  puts [entry["name"].as_s, engine.inputs_unchanged?,
        base.map { |goto, bitmap| [KernelFollowObservations.key(goto), Lrama::Bitmap.to_array(bitmap)] },
        relation.map { |goto, dependencies| [KernelFollowObservations.key(goto), dependencies.map { |dependency| KernelFollowObservations.key(dependency) }] },
        KernelFollows.memberships(engine),
        engine.gotos.map { |goto| [KernelFollowObservations.key(goto), goto.from_state.successor_dependencies(goto).map { |dependency| KernelFollowObservations.key(dependency) }] }].to_json
end

grammar, _ = KernelFollows.build("%%\nstart: 'a';\n")
engine = KernelFollows::Engine.new(grammar)
engine.compute_membership
puts ["empty", engine.inputs_unchanged?, engine.base_bitmaps.empty?, engine.internal_relation.empty?, KernelFollows.memberships(engine)].to_json
