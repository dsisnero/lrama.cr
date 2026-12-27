# C6: use the same harness with the pinned main and current implementation.
require "../../src/lrama"
require "json"

cases_path, driver_path, out_dir, repeats_text = ARGV
entries = JSON.parse(File.read(cases_path)).as_a
repeats = repeats_text.to_i
modes = [{"lalr", "none"}, {"ielr", "none"}]
{% unless flag?(:c6_baseline) %}
  modes << {"pslr", "full"}
{% end %}
repeats.times do |run|
  program = IO::Memory.new
  program.puts "require \"../../src/lrama/runtime\""
  program.puts File.read(driver_path)
  entries.each_with_index do |entry, index|
    modes.each do |lr, lac|
      GC.collect
      allocated = GC.stats.total_bytes
      started = Time.instant
      file = Lrama::Lexer::GrammarFile.new("benchmark.y", entry["source"].as_s)
      grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(file)).parse
      grammar.define["lr.type"] = lr
      grammar.define["parse.lac"] = lac
      {% unless flag?(:c6_baseline) %}
        if lr == "pslr" && entry["name"].as_s == "overlap"
          grammar.lexer_spec.not_nil!.lexical_precedences << Lrama::LexerSpec::LexicalPrecedence.new("WORD", "KW", "<~", true, :longest, 1)
        end
      {% end %}
      grammar.prepare
      grammar.validate!
      states = Lrama::States.new(grammar)
      states.compute
      states.compute_ielr if lr == "ielr"
      {% unless flag?(:c6_baseline) %}
        states.compute_pslr if lr == "pslr"
      {% end %}
      table = Lrama::TableBuilder.new(states, grammar)
      tables = table.to_tables
      name = "Product#{index}#{lr.capitalize}"
      source = String.build do |output|
        Lrama::Generator::Crystal.new(grammar, tables, name, true).render(output)
      end
      milliseconds = started.elapsed.total_milliseconds
      allocated = GC.stats.total_bytes - allocated
      core_table_bytes = {tables.yypact, tables.yypgoto, tables.yydefact, tables.yydefgoto,
                          tables.yytable, tables.yycheck, tables.yyr1, tables.yyr2}.sum(&.size) * sizeof(Int32)
      puts({workload: entry["name"].as_s, lr: lr, lac: lac, run: run, generation_ms: milliseconds,
            allocated_bytes: allocated, states: states.states_count, table_entries: table.yytable.size,
            core_table_bytes: core_table_bytes, source_bytes: source.bytesize, input_bytes: entry["input"].as_s.bytesize}.to_json)
      program.puts source
      program.puts "class #{name}"
      program.puts "  def measured_result; value_stack[-2]?.as?(Int32); end"
      program.puts "  getter measured_error_offsets = [] of Tuple(Int32, Int32)"
      program.puts "  protected def on_error(token : Lrama::Runtime::Token)"
      program.puts "    location = token.location || raise \"Missing observed error location\""
      program.puts "    @measured_error_offsets << {location.first_column - 1, location.last_column - 1}"
      program.puts "    super"
      program.puts "  end"
      program.puts "end"
      program.puts "measure_product(#{entry["name"].as_s.inspect}, #{lr.inspect}, #{lac.inspect}, #{name}, #{name}Lexer, #{entry["input"].as_s.inspect}, #{entry["result"].as_i}, #{entry["diagnostics"].as_i}, #{entry["events"].to_json})"
    end
  end
  File.write(File.join(out_dir, "program.cr"), program.to_s) if run == 0
end
