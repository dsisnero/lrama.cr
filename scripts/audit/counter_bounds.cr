# Integer sequences from the pinned Ruby Counter contract.
require "../../src/lrama/grammar/counter"

File.each_line("spec/fixtures/counter_seeds.txt") do |seed|
  counter = Lrama::Grammar::Counter.new(seed.to_big_i)
  puts "#{seed}=#{Array.new(4) { counter.increment.to_s }.join(",")}"
end
