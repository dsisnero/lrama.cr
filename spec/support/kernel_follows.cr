require "./conflict_counts"

module KernelFollows
  alias Goto = Lrama::State::Action::Goto
  alias Bitmaps = Hash(Goto, Lrama::Bitmap::Bitmap)

  class Engine < Lrama::States
    getter last_base = Bitmaps.new
    getter base_snapshot = Bitmaps.new
    getter base_ids = {} of Goto => UInt64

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
      last_base == base_snapshot && last_base.transform_values(&.object_id) == base_ids
    end

    private def compute_goto_bitmaps
      @last_base = super
      @base_snapshot = last_base.transform_values(&.dup)
      @base_ids = last_base.transform_values(&.object_id)
      last_base
    end
  end

  class CountingTarget < Lrama::State
    getter queries = 0

    def nterm_transitions
      @queries += 1
      super
    end
  end

  def self.high_text
    alternatives = Array.new(132) { |index| "P target #{index.even? ? "optional" : "mandatory"}" }
    "%token P\n%%\nstart: #{alternatives.join(" | ")};\ntarget: %empty | 't';\noptional: %empty | 'o';\nmandatory: 'm';\n"
  end

  def self.build(text : String)
    grammar, _ = ConflictCountCases.build(text)
    engine = Engine.new(grammar)
    engine.compute
    {grammar, engine}
  end

  def self.memberships(engine : Engine)
    engine.gotos.map do |goto|
      {goto.from_state.id, goto.next_sym.number, goto.from_state.follow_kernel_items[goto].map { |item, value| {item.rule_id, item.position, value} }}
    end
  end
end
