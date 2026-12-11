require "json"
require_relative "../../lrama/lib/lrama"

module ReadFollowObservations
  class Engine < Lrama::States
    attr_reader :direct_read_sets_raw, :read_sets_raw, :follow_sets_raw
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
    def direct_bitmaps
      @direct_read_sets
    end
    def read_bitmaps
      @read_sets
    end
    def follow_bitmaps
      @follow_sets
    end
    def gotos
      nterm_transitions
    end
    def missing_base(phase, edge)
      nodes = gotos
      raise "Expected three gotos" unless nodes.size == 3
      base = nodes.first(2).to_h { |goto| [goto, 1] }
      relation = edge ? {nodes.first => [nodes.last]} : {}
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
  def self.build(text)
    grammar = Lrama::Parser.new(text, "read_follow.y").parse
    grammar.prepare
    grammar.validate!
    engine = Engine.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
    engine.prepare_lr0
    [grammar, engine]
  end
  def self.rows(bitmaps)
    bitmaps.map { |goto, bitmap| [goto.from_state.id, goto.next_sym.number, Lrama::Bitmap.to_array(bitmap)] }
  end
  def self.relation(rows)
    rows.map { |goto, edges| [[goto.from_state.id, goto.next_sym.number], edges.map { |edge| [edge.from_state.id, edge.next_sym.number] }] }
  end
end

cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")) + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")) + JSON.parse(File.read("spec/fixtures/kernel_follows/cases.json")) + JSON.parse(File.read("spec/fixtures/read_follow_sets/cases.json"))
cases << {"name" => "empty", "text" => "%%\nstart: 'a';\n"}
cases.each do |entry|
  grammar, built = ReadFollowObservations.build(entry["text"])
  engine = entry["name"] == "empty" ? ReadFollowObservations::Engine.new(grammar, Lrama::Tracer.new(Lrama::Logger.new)) : built
  engine.direct_phase
  direct = engine.direct_bitmaps.dup
  engine.read_phase
  read = engine.read_bitmaps.dup
  engine.includes_phase
  engine.follow_phase
  puts ["phases", entry["name"], ReadFollowObservations.rows(engine.direct_bitmaps), ReadFollowObservations.relation(engine.reads_relation),
        ReadFollowObservations.rows(engine.read_bitmaps), ReadFollowObservations.relation(engine.includes_relation), ReadFollowObservations.rows(engine.follow_bitmaps),
        engine.direct_bitmaps == direct, engine.read_bitmaps == read].to_json
end

["read", "follow"].each do |phase|
  [false, true].each do |edge|
    _, engine = ReadFollowObservations.build("%%\nstart: left right;\nleft: 'a';\nright: 'b';\n")
    begin
      result = engine.missing_base(phase, edge)
      outcome = ["ok", engine.gotos.map { |goto| result[goto]&.then { |bitmap| Lrama::Bitmap.to_array(bitmap) } }]
    rescue => error
      outcome = ["error", error.class.name]
    end
    puts ["missing", phase, edge, outcome].to_json
  end
end
