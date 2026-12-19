# Standalone native boundary execution, independent of the full parser/shards.
require "json"
require "../../src/lrama/grammar/counter"

seeds = File.read_lines("spec/fixtures/counter_seeds.txt")
actual = seeds.map do |seed|
  counter = Lrama::Grammar::Counter.new(seed.to_big_i)
  "#{seed}=#{Array.new(4) { counter.increment.to_s }.join(",")}"
end
raise "Native Counter differs from pinned Ruby oracle" unless actual == File.read_lines("plans/parity/counter-bounds/ruby.txt")
puts({version: 1, tests: [{id: "counter-native", collected: seeds.size, executed: seeds.size,
                           passed: seeds.size, skipped: 0}]}.to_json)
