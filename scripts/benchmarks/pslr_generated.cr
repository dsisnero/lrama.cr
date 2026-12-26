require "json"
require "../../src/lrama"

out_dir = ARGV[0]? || raise "Usage: pslr_generated.cr OUT_DIR"
Dir.mkdir_p(out_dir)

def build_crg(grammar_text : String, class_name : String, lr_type : String)
  file = Lrama::Lexer::GrammarFile.new("#{class_name}.crg", grammar_text)
  ast = Lrama::Crg::Parser.new(file).parse
  started = Time.instant
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_ielr if lr_type == "ielr"
  states.compute_pslr if lr_type == "pslr"
  table = Lrama::TableBuilder.new(states, grammar)
  generated_source = String.build do |io|
    Lrama::Generator::Crystal.new(grammar, table.to_tables, class_name).render(io)
  end
  elapsed_ms = started.elapsed.total_milliseconds
  {
    states:                 states.states_count,
    table_entries:          table.yytable.size,
    profile_tokens:         table.state_token_profiles.sum(&.size),
    scanner_accept_cells:   table.scanner_accepts.try(&.defined_count) || 0,
    scanner_fallback_cells: table.scanner_accepts.try(&.fallback_count) || 0,
    source_bytes:           generated_source.bytesize,
    generation_ms:          elapsed_ms,
  }
end

mixed_source = File.read(File.join("spec", "fixtures", "pslr", "mixed_context.crg"))
benchmark_template = <<-'CRG'
  grammar PslrBench
    start start
    lr :__LR__
    require "../../src/lrama/runtime"
    tokens do
      skip /[ \t]+/
      token NUM : Int32 = /[0-9]+/ do |text|
        text.to_i32
      end
      token PLUS : String = "+"
    end
    rule start : Int32
      | n: expr => n
    end
    rule expr : Int32
      | n: NUM => n
      | l: expr, PLUS, r: NUM => l + r
    end
  end
  CRG

["lalr", "ielr", "pslr"].each do |lr_type|
  mixed_text = mixed_source.sub("lr :pslr", "lr :#{lr_type}")
  mixed = build_crg(mixed_text, "Mixed#{lr_type.capitalize}Parser", lr_type)
  mixed_source_text = String.build do |io|
    file = Lrama::Lexer::GrammarFile.new("mixed_#{lr_type}.crg", mixed_text)
    ast = Lrama::Crg::Parser.new(file).parse
    grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr if lr_type == "ielr"
    states.compute_pslr if lr_type == "pslr"
    table = Lrama::TableBuilder.new(states, grammar)
    Lrama::Generator::Crystal.new(grammar, table.to_tables, "Mixed#{lr_type.capitalize}Parser").render(io)
  end
  File.write(File.join(out_dir, "mixed_#{lr_type}_parser.cr"), mixed_source_text)

  bench_text = benchmark_template.sub("__LR__", lr_type)
  class_name = "Bench#{lr_type.capitalize}Parser"
  metrics = build_crg(bench_text, class_name, lr_type)
  bench_source = String.build do |io|
    file = Lrama::Lexer::GrammarFile.new("bench_#{lr_type}.crg", bench_text)
    ast = Lrama::Crg::Parser.new(file).parse
    grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    states.compute_ielr if lr_type == "ielr"
    states.compute_pslr if lr_type == "pslr"
    table = Lrama::TableBuilder.new(states, grammar)
    Lrama::Generator::Crystal.new(grammar, table.to_tables, class_name).render(io)
  end
  bench_source = bench_source.sub("require \"lrama/runtime\"", "require \"../../src/lrama/runtime\"")
  File.write(File.join(out_dir, "bench_#{lr_type}_parser.cr"), bench_source)

  puts({
    scenario: "mixed_context",
    lr_type:  lr_type,
    metrics:  mixed,
  }.to_json)
  puts({
    scenario: "arithmetic",
    lr_type:  lr_type,
    metrics:  metrics,
  }.to_json)
end

driver = <<-'CR'
require "json"
require "./bench_lalr_parser"
require "./bench_ielr_parser"
require "./bench_pslr_parser"

iterations = ENV.fetch("PSLR_BENCH_ITERATIONS", "2000").to_i
terms = ENV.fetch("PSLR_BENCH_TERMS", "16").to_i
input = (1..terms).map(&.to_s).join("+")
expected = terms * (terms + 1) // 2

macro bench_variant(name, parser_class, lexer_class)
  parser = {{parser_class}}.new
  100.times { parser.parse({{lexer_class}}.new(input)) }
  3.times do |run|
    GC.collect
    allocated = GC.stats.total_bytes
    started = Time.instant
    checksum = 0
    iterations.times do
      raise "parse failed" unless parser.parse({{lexer_class}}.new(input)) == 0
      checksum += parser.result || 0
    end
    milliseconds = started.elapsed.total_milliseconds
    allocated = GC.stats.total_bytes - allocated
    raise "result mismatch" unless checksum == expected * iterations
    puts({variant: {{name}}, run: run, iterations: iterations, terms: terms,
          milliseconds: milliseconds, allocated_bytes: allocated, checksum: checksum}.to_json)
  end
end

bench_variant("lalr", BenchLalrParser, BenchLalrParserLexer)
bench_variant("ielr", BenchIelrParser, BenchIelrParserLexer)
bench_variant("pslr", BenchPslrParser, BenchPslrParserLexer)
CR
File.write(File.join(out_dir, "pslr_runtime_driver.cr"), driver)
