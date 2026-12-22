require "json"
require "../../src/lrama"

ROOT = "temp/cli-lifecycle-options"

private def setup_files
  Dir.mkdir_p("#{ROOT}/dir.name")
  File.write("#{ROOT}/input.y", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/first.y", "%%\nfirst: 'b';\n")
  File.write("#{ROOT}/second.y", "%%\nsecond: 'c';\n")
  File.write("#{ROOT}/out.", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/plain", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/.a.b", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/dir.name/grammar.name.y", "%%\nstart: 'a';\n")
end

private def expand(argv : Array(String)) : Array(String)
  argv.map { |arg| arg.gsub("{root}", ROOT) }
end

private def pairs(hash : Hash(Symbol, Bool)?) : Array(Tuple(String, Bool))?
  hash.try { |value| value.map { |key, entry| {key.to_s, entry} } }
end

private def snapshot(options : Lrama::Options)
  [
    options.skeleton, options.locations?, options.header?, options.header_file,
    options.report_file, options.outfile, options.error_recovery?, options.grammar_file,
    pairs(options.trace_opts), pairs(options.report_opts), options.warnings?,
    options.debug?, options.define.to_a, options.diagram?, options.diagram_file,
    pairs(options.profile_opts),
  ]
end

private def stream_observation(y : IO)
  stdin = y.same?(STDIN)
  closed_on_return = y.closed?
  content = stdin ? nil : y.gets_to_end
  y.close unless stdin
  {stdin, closed_on_return, content, y.closed?}
end

private def fresh_observations : Array(String)
  JSON.parse(File.read("spec/fixtures/cli_lifecycle/options.json")).as_a.map do |entry|
    argv = expand(entry["argv"].as_a.map(&.as_s))
    before = argv.dup
    options = Lrama::OptionParser.parse(argv)
    {"fresh", entry["name"].as_s, before, argv, snapshot(options), stream_observation(options.y)}.to_json
  end
end

private def reuse_observations : Array(String)
  JSON.parse(File.read("spec/fixtures/cli_lifecycle/lifecycle.json")).as_a.map do |scenario|
    parser = Lrama::OptionParser.new
    streams = [] of IO
    previous_options = nil.as(Lrama::Options?)
    previous_define = nil.as(Hash(String?, String?)?)
    previous_stream = nil.as(IO?)
    steps = scenario["steps"].as_a.map_with_index do |raw_argv, index|
      argv = expand(raw_argv.as_a.map(&.as_s))
      before = argv.dup
      options = parser.parse(argv)
      y = options.y
      label : String | Int32 =
        if y.same?(STDIN)
          "stdin"
        else
          found = streams.index { |stream| stream.same?(y) }
          unless found
            found = streams.size
            streams << y
          end
          found
        end
      options_same = previous_options ? options.same?(previous_options) : false
      define_same = previous_define ? options.define.same?(previous_define) : false
      stream_same = previous_stream ? y.same?(previous_stream) : false
      record = {"step", index, before, argv, options_same, define_same, label, stream_same, snapshot(options)}
      previous_options = options
      previous_define = options.define
      previous_stream = y
      record
    end
    stream_records = [] of JSON::Any
    streams.each_with_index do |stream, index|
      closed = stream.closed?
      content = stream.gets_to_end
      stream.close
      stream_records << JSON.parse({index, false, closed, content, stream.closed?}.to_json)
    end
    stream_records.unshift(JSON.parse({"stdin", true, STDIN.closed?, nil, STDIN.closed?}.to_json))
    {"reuse", scenario["name"].as_s, steps, stream_records}.to_json
  end
end

private def grammar_observations : Array(String)
  JSON.parse(File.read("spec/fixtures/cli_lifecycle/grammar.json")).as_a.map do |entry|
    argv = expand(entry["argv"].as_a.map(&.as_s))
    before = argv.dup
    options = Lrama::OptionParser.parse(argv)
    initial = options.define.to_a
    source = entry["source"].as_s
    grammar = Lrama::GrammarParser.new(
      Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("virtual.y", source)),
      false,
      options.define
    ).parse
    same = grammar.define.same?(options.define)
    parsed = grammar.define.to_a
    ielr = grammar.ielr_defined?
    options.define["after_option"] = "from-option"
    grammar.define["after_grammar"] = nil
    {
      "grammar", entry["name"].as_s, before, argv, initial, same, parsed, ielr,
      grammar.define.to_a, options.define.to_a, grammar.define.same?(options.define),
    }.to_json
  end
end

private def error_record(name : String, raw_argv : Array(String))
  argv = expand(raw_argv)
  begin
    options = Lrama::OptionParser.parse(argv)
    {name, "ok", snapshot(options), stream_observation(options.y), argv}
  rescue ex
    {name, "error", ex.class.name, ex.message, argv}
  end
end

private def native_exit_record(name : String, raw_argv : Array(String))
  argv = expand(raw_argv)
  begin
    options = Lrama::OptionParser.parse(argv)
    {name, "ok", argv}
  rescue ex
    {name, "error", ex.class.name, ex.message, argv}
  end
end

private def boundary_observations
  observations = [] of JSON::Any
  options = Lrama::OptionParser.parse(expand(["#{ROOT}/input.y"]))
  observations << JSON.parse({"defaults-file", snapshot(options), stream_observation(options.y)}.to_json)
  options = Lrama::OptionParser.parse(["-", "virtual.y"])
  observations << JSON.parse({"defaults-named-stdin", snapshot(options), stream_observation(options.y)}.to_json)
  observations << JSON.parse(error_record("missing-file", ["#{ROOT}/missing.y"]).to_json)
  observations << JSON.parse(native_exit_record("missing-grammar", [] of String).to_json)
  observations << JSON.parse(native_exit_record("stdin-missing-name", ["-"]).to_json)
  observations << JSON.parse(error_record("invalid-option", ["--nope", "-", "virtual.y"]).to_json)
  observations << JSON.parse(error_record("missing-option", ["-r"]).to_json)
  observations << JSON.parse(error_record("invalid-after-consumption", ["--locations", "--header=", "--nope", "-", "virtual.y"]).to_json)
  observations << JSON.parse(error_record("missing-after-empty-optional", ["--header=", "--output"]).to_json)
  observations << JSON.parse(error_record("invalid-report", ["--report=bogus", "-", "virtual.y"]).to_json)
  observations << JSON.parse(error_record("invalid-trace", ["--trace=bogus", "-", "virtual.y"]).to_json)
  observations << JSON.parse(error_record("invalid-profile", ["--profile=bogus", "-", "virtual.y"]).to_json)
  cst_argv = expand(["--cst", "-", "virtual.y"])
  cst_options = Lrama::OptionParser.parse(cst_argv)
  observations << JSON.parse({"cst", "ok", snapshot(cst_options), cst_options.cst?, cst_options.cst_file, stream_observation(cst_options.y), cst_argv}.to_json)
  observations << JSON.parse(error_record("empty-csv-report", ["--report=,states,", "-", "virtual.y"]).to_json)
  observations << JSON.parse(error_record("empty-csv-trace", ["--trace=,time,", "-", "virtual.y"]).to_json)
  observations
end

setup_files
if ARGV.includes?("--boundaries")
  puts boundary_observations.map(&.to_json).join('\n')
  exit
end

observations = fresh_observations + reuse_observations + grammar_observations
if ARGV.includes?("--receipt")
  raise "Native CLI option/lifecycle contracts changed" unless observations == File.read_lines("spec/fixtures/cli_lifecycle/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "cli-lifecycle-logos" {% else %} "cli-lifecycle-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
