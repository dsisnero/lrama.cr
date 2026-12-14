# Render a release benchmark comparing the parser hot loop with the supplied
# baseline parser source. The generated grammar/actions/lexer are identical.
require "../../src/lrama"

baseline = File.read(ARGV[0]).sub("abstract class Parser", "abstract class BaselineParser < Parser")
grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("runtime-benchmark.y", <<-'GRAMMAR'))).parse
%token NUM PLUS
%left PLUS
%lexer {
  token NUM /[0-9]/ int
  token PLUS "+"
}
%%
start: expr;
expr: NUM | expr PLUS NUM { $$ = $1.as(Int32) + $3.as(Int32); };
GRAMMAR
grammar.prepare
grammar.validate!
states = Lrama::States.new(grammar)
states.compute
tables = Lrama::TableBuilder.new(states, grammar).to_tables
File.open(ARGV[1], "w") do |output|
  output.puts "require \"../../src/lrama/runtime\""
  output.puts "require \"json\""
  output.puts baseline
  ["Current", "Previous"].each do |name|
    rendered = IO::Memory.new
    Lrama::Generator::Crystal.new(grammar, tables, name).render(rendered)
    source = rendered.to_s
    source = source.sub("< Lrama::Runtime::Parser", "< Lrama::Runtime::BaselineParser") if name == "Previous"
    output.puts source
    output.puts "class #{name}"
    output.puts "  def observed_value; value_stack[-2]?; end"
    output.puts "end"
  end
  output.puts <<-'CRYSTAL'
iterations = ENV.fetch("RUNTIME_BENCH_ITERATIONS", "10000").to_i
terms = ENV.fetch("RUNTIME_BENCH_TERMS", "8").to_i
raise "Invalid iteration/term count" unless iterations > 0 && terms > 0
input = Array.new(terms) { |i| ((i % 8) + 1).to_s }.join("+")
expected_value = (terms // 8) * 36 + (1..(terms % 8)).sum
current = Current.new
previous = Previous.new
[current, previous].each { |parser| 500.times { parser.parse(CurrentLexer.new(input)) } }
3.times do |run|
  # Alternate order to reduce systematic warmup/order bias.
  parsers = run.odd? ? [current, previous] : [previous, current]
  parsers.each do |parser|
    GC.collect
    allocated = GC.stats.total_bytes
    started = Time.instant
    checksum = 0
    iterations.times do
      raise "Parse failed" unless parser.parse(CurrentLexer.new(input)) == 0
      checksum += parser.observed_value.as(Int32)
    end
    milliseconds = started.elapsed.total_milliseconds
    allocated = GC.stats.total_bytes - allocated
    raise "Semantic result changed" unless checksum == expected_value * iterations
    puts({parser: parser.class.name, run: run, iterations: iterations, terms: terms, milliseconds: milliseconds,
          allocated_bytes: allocated, checksum: checksum}.to_json)
  end
end
CRYSTAL
end
