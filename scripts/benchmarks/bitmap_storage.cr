# Compile once per backend in release mode; cold + three warm runs by default.
require "json"
require "digest/sha256"
require "../../src/lrama"

label = ARGV[0]? || "current"
runs = ENV.fetch("BITMAP_RUNS", "4").to_i
count = ENV.fetch("BITMAP_COUNT", "1000").to_i
iterations = ENV.fetch("BITMAP_GRAMMAR_ITERATIONS", "50").to_i
raise "BITMAP_GRAMMAR_ITERATIONS must be positive" if iterations < 1
raise "BITMAP_RUNS must include a cold and at least two warm runs" if runs < 3
raise "BITMAP_COUNT must be positive" if count < 1

{"dense1024" => (0...1024).to_a, "sparse1024" => [0, 31, 64, 511, 1023], "singleton100000" => [100_000]}.each do |name, positions|
  runs.times do |run|
    GC.collect
    allocated = GC.stats.total_bytes
    started = Time.instant
    bitmaps = Array.new(count) { Lrama::Bitmap.from_array(positions) }
    elapsed = started.elapsed.total_milliseconds
    allocated = GC.stats.total_bytes - allocated
    checksum = bitmaps.sum(&.size.to_i64)
    raise "membership mismatch" unless checksum == count.to_i64 * positions.size
    puts({label: label, scenario: name, run: run, count: count, milliseconds: elapsed, allocated_bytes: allocated, checksum: checksum}.to_json)
  end
end

["samples/json.y", "samples/sql.y", "lrama/spec/fixtures/integration/ielr.y"].each do |path|
  text = File.read(path)
  runs.times do |run|
    elapsed_total = 0.0
    allocated_total = 0_u64
    fingerprint = ""
    state_count = 0
    iterations.times do
      grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new(path, text))).parse
      GC.collect
      allocated = GC.stats.total_bytes
      started = Time.instant
      grammar.prepare
      grammar.validate!
      states = Lrama::States.new(grammar)
      states.compute
      states.compute_ielr if path.ends_with?("ielr.y")
      elapsed = started.elapsed.total_milliseconds
      allocated = GC.stats.total_bytes - allocated
      snapshot = String.build do |io|
        grammar.symbols.each { |symbol| io << [symbol.number, Lrama::Bitmap.to_array(symbol.first_set_bitmap || Lrama::Bitmap.from_array([] of Int32))].to_json << '\n' }
        states.states.each do |state|
          io << [state.id, state.kernels.map { |item| [item.rule.id, item.position] }, state.reduces.map { |reduce| [reduce.rule.id, reduce.look_ahead.try(&.map(&.number))] }].to_json << '\n'
        end
        io << states.la.transform_values { |rules| rules.transform_values { |symbols| symbols.map(&.number) } }.to_json
      end
      elapsed_total += elapsed
      allocated_total += allocated
      observed = Digest::SHA256.hexdigest(snapshot)
      raise "unstable state fingerprint" unless fingerprint.empty? || fingerprint == observed
      fingerprint = observed
      state_count = states.states_count
    end
    puts({label: label, scenario: path, run: run, iterations: iterations, milliseconds: elapsed_total, allocated_bytes: allocated_total, states: state_count, fingerprint: fingerprint}.to_json)
  end
end
