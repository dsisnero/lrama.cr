# frozen_string_literal: true
# Run the pinned source implementation; emit collection counts only after comparison.
require 'json'
require File.join(ARGV.fetch(0), 'lib/lrama/grammar/counter')
seeds = File.readlines('spec/fixtures/counter_seeds.txt', chomp: true)
actual = seeds.map do |seed|
  counter = Lrama::Grammar::Counter.new(Integer(seed, 10))
  "#{seed}=#{Array.new(4) { counter.increment.to_s }.join(',')}"
end
abort 'Ruby Counter oracle changed' unless actual == File.readlines('plans/parity/counter-bounds/ruby.txt', chomp: true)
puts JSON.generate(version: 1, tests: [{ id: 'counter-source', collected: seeds.size, executed: seeds.size,
                                      passed: seeds.size, skipped: 0 }])
