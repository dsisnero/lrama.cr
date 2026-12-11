require "./conflict_counts"

module ReadFollowSets
  alias Goto = Lrama::State::Action::Goto
  alias Bitmaps = Hash(Goto, Lrama::Bitmap::Bitmap)
  alias Relation = Hash(Goto, Array(Goto))

  class Engine < Lrama::States
    def prepare_lr0
      compute_lr0_states
    end

    def direct_phase
      compute_direct_read_sets
      compute_reads_relation
    end

    def read_phase
      compute_read_sets
    end

    def includes_phase
      compute_includes_and_lookback_relations
    end

    def follow_phase
      compute_follow_sets
    end

    def reset_phases
      clear_look_ahead_sets
    end

    def gotos
      nterm_transitions
    end

    def direct_bitmaps
      @direct_read_sets
    end

    def read_bitmaps
      @read_sets
    end

    def follow_bitmaps
      @follow_sets
    end

    def configure(direct : Bitmaps, reads : Relation, includes : Relation)
      @direct_read_sets = direct
      @reads_relation = reads
      @includes_relation = includes
    end

    def missing_base(phase : String, edge : Bool)
      nodes = gotos
      raise "Expected three gotos" unless nodes.size == 3
      base = nodes.first(2).to_h { |goto| {goto, Set{0}} }
      relation = edge ? {nodes.first => [nodes.last]} : Relation.new
      if phase == "read"
        @direct_read_sets = base
        @reads_relation = relation
        read_phase
        @read_sets
      else
        @read_sets = base
        @includes_relation = relation
        follow_phase
        @follow_sets
      end
    end
  end

  def self.build(text : String)
    grammar, _ = ConflictCountCases.build(text)
    engine = Engine.new(grammar)
    engine.prepare_lr0
    {grammar, engine}
  end

  def self.rows(bitmaps : Bitmaps)
    bitmaps.map { |goto, bitmap| {goto.from_state.id, goto.next_sym.number, Lrama::Bitmap.to_array(bitmap)} }
  end
end
