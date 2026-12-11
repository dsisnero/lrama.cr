require "./conflict_counts"

module FollowBitmapCases
  alias Goto = Lrama::State::Action::Goto
  alias Bitmaps = Hash(Goto, Lrama::Bitmap::Bitmap)

  class Engine < Lrama::States
    @latest_follow_bitmaps : Bitmaps?
    getter? follow_input_reused = false

    def prepare_follow_bitmaps
      compute_predecessors
      compute_follow_kernel_items
      compute_always_follows
    end

    def propagate_follow_bitmaps(bitmaps : Bitmaps)
      compute_goto_follows(bitmaps)
    end

    def follow_dependencies
      compute_goto_internal_or_predecessor_dependencies
    end

    private def compute_always_follows : Bitmaps
      bitmaps = super
      @latest_follow_bitmaps = bitmaps
      bitmaps
    end

    private def compute_goto_follows(always_follows : Bitmaps)
      @follow_input_reused = @latest_follow_bitmaps.try(&.same?(always_follows)) || false
      super
    end

    private def compute_always_follows_bitmaps
      raise "Follow propagation reconstructed bitmaps from symbol arrays"
    end
  end

  def self.build(text : String)
    grammar, _ = ConflictCountCases.build(text)
    engine = Engine.new(grammar)
    engine.compute
    {grammar, engine}
  end
end
