require "../../spec/support/read_follow_sets"

module ReadFollowObservations
  def self.relation(rows)
    rows.map { |goto, edges| [[goto.from_state.id, goto.next_sym.number], edges.map { |edge| [edge.from_state.id, edge.next_sym.number] }] }
  end
end

cases = JSON.parse(File.read("spec/fixtures/state_transitions/cases.json")).as_a + JSON.parse(File.read("spec/fixtures/annotation_paths/cases.json")).as_a + JSON.parse(File.read("spec/fixtures/kernel_follows/cases.json")).as_a + JSON.parse(File.read("spec/fixtures/read_follow_sets/cases.json")).as_a
cases << JSON.parse({"name" => "empty", "text" => "%%\nstart: 'a';\n"}.to_json)
cases.each do |entry|
  grammar, built = ReadFollowSets.build(entry["text"].as_s)
  engine = entry["name"].as_s == "empty" ? ReadFollowSets::Engine.new(grammar) : built
  engine.direct_phase
  direct = engine.direct_bitmaps.transform_values(&.dup)
  engine.read_phase
  read = engine.read_bitmaps.transform_values(&.dup)
  engine.includes_phase
  engine.follow_phase
  puts ["phases", entry["name"].as_s, ReadFollowSets.rows(engine.direct_bitmaps), ReadFollowObservations.relation(engine.reads_relation),
        ReadFollowSets.rows(engine.read_bitmaps), ReadFollowObservations.relation(engine.includes_relation), ReadFollowSets.rows(engine.follow_bitmaps),
        engine.direct_bitmaps == direct, engine.read_bitmaps == read].to_json
end

["read", "follow"].each do |phase|
  [false, true].each do |edge|
    _, engine = ReadFollowSets.build("%%\nstart: left right;\nleft: 'a';\nright: 'b';\n")
    result = engine.missing_base(phase, edge)
    puts ["missing", phase, edge, ["ok", engine.gotos.map { |goto| Lrama::Bitmap.to_array(result[goto]) }]].to_json
  end
end
