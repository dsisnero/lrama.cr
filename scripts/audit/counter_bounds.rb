# Integer sequences from the pinned Ruby Counter contract.
require_relative "../../lrama/lib/lrama/grammar/counter"

File.foreach("spec/fixtures/counter_seeds.txt", chomp: true) do |seed|
  counter = Lrama::Grammar::Counter.new(Integer(seed, 10))
  puts "#{seed}=#{Array.new(4) { counter.increment.to_s }.join(",")}"
end
