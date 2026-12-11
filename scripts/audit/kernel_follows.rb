require "json"
require_relative "../../lrama/lib/lrama"

module KernelFollowObservations
  class Engine < Lrama::States
    attr_reader :last_base, :base_snapshot
    def base_bitmaps
      compute_goto_bitmaps
    end
    def internal_relation
      compute_goto_internal_relation
    end
    def compute_membership
      compute_follow_kernel_items
    end
    def gotos
      nterm_transitions
    end
    def inputs_unchanged?
      last_base == base_snapshot
    end
    def compute_goto_bitmaps
      @last_base = super
      @base_snapshot = last_base.dup
      last_base
    end
  end
  def self.key(goto)
    [goto.from_state.id, goto.next_sym.number]
  end
  def self.build(text)
    grammar = Lrama::Parser.new(text, "kernels.y").parse
    grammar.prepare
    grammar.validate!
    engine = Engine.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
    engine.compute
    [grammar, engine]
  end
  def self.memberships(engine)
    engine.gotos.map do |goto|
      values = goto.from_state.follow_kernel_items.fetch(goto)
      raise "Expected source identity map" unless values.compare_by_identity?
      unless values.empty?
        item = values.keys.first
        fresh = Lrama::State::Item.new(rule: item.rule, position: item.position)
        raise "Fresh Item unexpectedly aliases an identity key" if values.key?(fresh)
      end
      [goto.from_state.id, goto.next_sym.number, values.map { |item, value| [item.rule_id, item.position, value] }]
    end
  end
end

alternatives = Array.new(132) { |index| "P target #{index.even? ? 'optional' : 'mandatory'}" }
high_text = "%token P\n%%\nstart: #{alternatives.join(' | ')};\ntarget: %empty | 't';\noptional: %empty | 'o';\nmandatory: 'm';\n"
cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")) + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")) + JSON.parse(File.read("spec/fixtures/kernel_follows/cases.json"))
cases << {"name" => "132-kernels", "text" => high_text}
cases.each do |entry|
  _, engine = KernelFollowObservations.build(entry["text"])
  base = engine.base_bitmaps
  relation = engine.internal_relation
  engine.compute_membership
  puts [entry["name"], engine.inputs_unchanged?,
        base.map { |goto, bitmap| [KernelFollowObservations.key(goto), Lrama::Bitmap.to_array(bitmap)] },
        relation.map { |goto, dependencies| [KernelFollowObservations.key(goto), dependencies.map { |dependency| KernelFollowObservations.key(dependency) }] },
        KernelFollowObservations.memberships(engine),
        engine.gotos.map { |goto| [KernelFollowObservations.key(goto), goto.from_state.successor_dependencies(goto).map { |dependency| KernelFollowObservations.key(dependency) }] }].to_json
end

grammar, _ = KernelFollowObservations.build("%%\nstart: 'a';\n")
engine = KernelFollowObservations::Engine.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
engine.compute_membership
puts ["empty", engine.inputs_unchanged?, engine.base_bitmaps.empty?, engine.internal_relation.empty?, KernelFollowObservations.memberships(engine)].to_json
