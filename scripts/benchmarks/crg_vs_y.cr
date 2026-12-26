require "json"
require "../../src/lrama"

out_dir = ARGV[0]? || raise "Usage: crg_vs_y.cr OUT_DIR"
Dir.mkdir_p(out_dir)

def generate_crg(text : String, class_name : String, lr_type : String)
  file = Lrama::Lexer::GrammarFile.new("#{class_name}.crg", text)
  ast = Lrama::Crg::Parser.new(file).parse
  started = Time.instant
  grammar = Lrama::Crg::Lowerer.new(ast, file, {} of String? => String?, false).lower
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_ielr if lr_type == "ielr"
  table = Lrama::TableBuilder.new(states, grammar)
  source = String.build do |io|
    Lrama::Generator::Crystal.new(grammar, table.to_tables, class_name).render(io)
  end
  elapsed = started.elapsed.total_milliseconds
  metrics = {states: states.states_count, table_entries: table.yytable.size,
             profile_tokens: table.state_token_profiles.sum(&.size), source_bytes: source.bytesize,
             generation_ms: elapsed}
  {metrics, source}
end

def generate_y(text : String, class_name : String, lr_type : String)
  file = Lrama::Lexer::GrammarFile.new("#{class_name}.y", text)
  started = Time.instant
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar)
  states.compute
  states.compute_ielr if lr_type == "ielr"
  table = Lrama::TableBuilder.new(states, grammar)
  source = String.build do |io|
    Lrama::Generator::Crystal.new(grammar, table.to_tables, class_name).render(io)
  end
  elapsed = started.elapsed.total_milliseconds
  metrics = {states: states.states_count, table_entries: table.yytable.size,
             profile_tokens: table.state_token_profiles.sum(&.size), source_bytes: source.bytesize,
             generation_ms: elapsed}
  {metrics, source}
end

crg_template = <<-'CRG'
  grammar Benchmark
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

y_template = <<-'Y'
  %{
  require "../../src/lrama/runtime"
  %}
  __LR_DEFINE__
  %token NUM PLUS
  %lexer {
    skip /[ \t]+/
    token NUM /[0-9]+/ int
    token PLUS "+"
  }
  %%
  start: expr { $$ = $1; };
  expr: NUM { $$ = $1; }
      | expr PLUS NUM { $$ = $1.as(Int32) + $3.as(Int32); }
      ;
  %%
  Y

stateful_crg = <<-'CRG'
  grammar StatefulBench
    start start
    lr :lalr
    require "../../src/lrama/runtime"
    tokens do
      skip /[ \t]+/
      state STRING
      token OPEN : String = /"/ in: INITIAL do |text|
        self.begin(STATE_STRING)
        text
      end
      token TEXT : String = /[a-z]+/ in: STRING
      token CLOSE : String = /"/ in: STRING do |text|
        self.begin(STATE_INITIAL)
        text
      end
      token PLUS : String = "+"
    end
    rule start : String
      | parts: separated_list(PLUS, item) => parts.join("+")
    end
    rule item : String
      | OPEN, text: TEXT, CLOSE => text
    end
  end
  CRG

["lalr", "ielr"].each do |lr_type|
  class_suffix = lr_type.capitalize
  crg_text = crg_template.sub("__LR__", lr_type)
  crg_class = "Crg#{class_suffix}Parser"
  metrics, source = generate_crg(crg_text, crg_class, lr_type)
  File.write(File.join(out_dir, "crg_#{lr_type}_parser.cr"), source)
  puts({frontend: "crg", lr_type: lr_type, backend: "default", mode: "stateless", metrics: metrics}.to_json)

  lr_define = lr_type == "ielr" ? "%define lr.type ielr" : ""
  y_text = y_template.sub("__LR_DEFINE__", lr_define)
  y_class = "Yy#{class_suffix}Parser"
  metrics, source = generate_y(y_text, y_class, lr_type)
  File.write(File.join(out_dir, "y_#{lr_type}_parser.cr"), source)
  puts({frontend: "y", lr_type: lr_type, backend: "default", mode: "stateless", metrics: metrics}.to_json)
end

stateful_metrics, stateful_source = generate_crg(stateful_crg, "CrgStatefulParser", "lalr")
File.write(File.join(out_dir, "crg_stateful_parser.cr"), stateful_source)
puts({frontend: "crg", lr_type: "lalr", backend: "default", mode: "stateful", metrics: stateful_metrics}.to_json)

runtime_driver = <<-'CR'
require "json"
require "./crg_lalr_parser"
require "./crg_ielr_parser"
require "./y_lalr_parser"
require "./y_ielr_parser"

iterations = ENV.fetch("CRG_VS_Y_ITERATIONS", "3000").to_i
terms = ENV.fetch("CRG_VS_Y_TERMS", "16").to_i
input = (1..terms).map(&.to_s).join("+")
expected = terms * (terms + 1) // 2
backend = {% if flag?(:use_logos_generated_lexer) %} "logos" {% else %} "default" {% end %}

macro bench_arithmetic(frontend, lr_type, parser_class, lexer_class)
  parser = {{parser_class}}.new
  100.times { raise "warmup failed" unless parser.parse({{lexer_class}}.new(input)) == 0 }
  3.times do |run|
    GC.collect
    allocated = GC.stats.total_bytes
    started = Time.instant
    iterations.times do
      raise "parse failed" unless parser.parse({{lexer_class}}.new(input)) == 0
      raise "result mismatch" unless parser.result == expected
    end
    milliseconds = started.elapsed.total_milliseconds
    allocated = GC.stats.total_bytes - allocated
    puts({frontend: {{frontend}}, lr_type: {{lr_type}}, backend: backend, mode: "stateless",
          run: run, iterations: iterations, terms: terms, milliseconds: milliseconds,
          allocated_bytes: allocated}.to_json)
  end
end

bench_arithmetic("crg", "lalr", CrgLalrParser, CrgLalrParserLexer)
bench_arithmetic("crg", "ielr", CrgIelrParser, CrgIelrParserLexer)
bench_arithmetic("y", "lalr", YyLalrParser, YyLalrParserLexer)
bench_arithmetic("y", "ielr", YyIelrParser, YyIelrParserLexer)
CR
File.write(File.join(out_dir, "runtime_driver.cr"), runtime_driver)

stateful_driver = <<-'CR'
require "json"
require "./crg_stateful_parser"

input = "\"foo\"+\"bar\""
iterations = ENV.fetch("CRG_VS_Y_ITERATIONS", "3000").to_i
parser = CrgStatefulParser.new
100.times { raise "warmup failed" unless parser.parse(CrgStatefulParserLexer.new(input)) == 0 }
3.times do |run|
  GC.collect
  allocated = GC.stats.total_bytes
  started = Time.instant
  iterations.times do
    raise "parse failed" unless parser.parse(CrgStatefulParserLexer.new(input)) == 0
    raise "result mismatch" unless parser.result == "foo+bar"
  end
  milliseconds = started.elapsed.total_milliseconds
  allocated = GC.stats.total_bytes - allocated
  puts({frontend: "crg", lr_type: "lalr", backend: "default", mode: "stateful",
        run: run, iterations: iterations, milliseconds: milliseconds,
        allocated_bytes: allocated}.to_json)
end
CR
File.write(File.join(out_dir, "stateful_driver.cr"), stateful_driver)
