require "../../spec/support/follow_bitmaps"

module FollowBitmapObservations
  def self.key(goto)
    [goto.from_state.id, goto.next_sym.number]
  end
end

cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")).as_a + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).as_a
cases.each do |entry|
  _, engine = FollowBitmapCases.build(entry["text"].as_s)
  bitmaps = engine.prepare_follow_bitmaps
  before = bitmaps.transform_values(&.dup)
  engine.propagate_follow_bitmaps(bitmaps)
  puts ["follows", entry["name"].as_s, bitmaps == before,
        bitmaps.map { |goto, bitmap| [FollowBitmapObservations.key(goto), Lrama::Bitmap.to_array(bitmap), goto.from_state.always_follows[goto].map(&.number), goto.from_state.goto_follows[goto].map(&.number)] },
        engine.follow_dependencies.map { |goto, dependencies| [FollowBitmapObservations.key(goto), dependencies.map { |dependency| FollowBitmapObservations.key(dependency) }] }].to_json
  engine.compute_ielr
  puts ["graph", entry["name"].as_s, engine.sr_conflicts_count, engine.rr_conflicts_count,
        engine.states.map { |state|
          [state.id, state.kernels.map { |item| [item.rule.id, item.position] },
           state.transitions.map { |step| [step.next_sym.number, step.to_state.id] },
           state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.number)), reduce.selected_look_ahead.map(&.number)] }]
        }].to_json
end
