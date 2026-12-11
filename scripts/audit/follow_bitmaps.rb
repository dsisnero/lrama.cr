require "json"
require_relative "../../lrama/lib/lrama"

module FollowBitmapObservations
  def self.key(goto)
    [goto.from_state.id, goto.next_sym.number]
  end
end

cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")) + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json"))
cases.each do |entry|
  grammar = Lrama::Parser.new(entry["text"], "follow_bitmaps.y").parse
  grammar.prepare
  grammar.validate!
  engine = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
  engine.compute
  engine.send(:compute_predecessors)
  engine.send(:compute_follow_kernel_items)
  bitmaps = engine.send(:compute_always_follows)
  before = bitmaps.dup
  engine.send(:compute_goto_follows, bitmaps)
  puts ["follows", entry["name"], bitmaps == before,
        bitmaps.map { |goto, bitmap| [FollowBitmapObservations.key(goto), Lrama::Bitmap.to_array(bitmap), Lrama::Bitmap.to_array(goto.from_state.always_follows.fetch(goto)), Lrama::Bitmap.to_array(goto.from_state.goto_follows.fetch(goto))] },
        engine.send(:compute_goto_internal_or_predecessor_dependencies).map { |goto, dependencies| [FollowBitmapObservations.key(goto), dependencies.map { |dependency| FollowBitmapObservations.key(dependency) }] }].to_json
  engine.compute_ielr
  puts ["graph", entry["name"], engine.sr_conflicts_count, engine.rr_conflicts_count,
        engine.states.map { |state|
          [state.id, state.kernels.map { |item| [item.rule.id, item.position] },
           state.transitions.map { |step| [step.next_sym.number, step.to_state.id] },
           state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead&.map(&:number), reduce.selected_look_ahead.map(&:number)] }]
        }].to_json
end
