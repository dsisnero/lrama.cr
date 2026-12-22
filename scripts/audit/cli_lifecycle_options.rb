require 'json'
require 'fileutils'
require 'stringio'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))

ROOT = 'temp/cli-lifecycle-options'

def setup_files
  FileUtils.mkdir_p("#{ROOT}/dir.name")
  File.write("#{ROOT}/input.y", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/first.y", "%%\nfirst: 'b';\n")
  File.write("#{ROOT}/second.y", "%%\nsecond: 'c';\n")
  File.write("#{ROOT}/out.", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/plain", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/.a.b", "%%\nstart: 'a';\n")
  File.write("#{ROOT}/dir.name/grammar.name.y", "%%\nstart: 'a';\n")
end

def expand(argv)
  argv.map { |arg| arg.gsub('{root}', ROOT) }
end

def pairs(hash)
  hash && hash.map { |key, value| [key.to_s, value] }
end

def snapshot(options)
  [
    options.skeleton, options.locations, options.header, options.header_file,
    options.report_file, options.outfile, options.error_recovery, options.grammar_file,
    pairs(options.trace_opts), pairs(options.report_opts), options.warnings,
    options.debug, options.define.to_a, options.diagram, options.diagram_file,
    pairs(options.profile_opts)
  ]
end

def stream_observation(y)
  stdin = y.equal?(STDIN)
  closed_on_return = y.closed?
  content = stdin ? nil : y.read
  y.close unless stdin
  [stdin, closed_on_return, content, y.closed?]
end

def fresh_observations
  JSON.parse(File.read('spec/fixtures/cli_lifecycle/options.json')).map do |entry|
    argv = expand(entry.fetch('argv'))
    before = argv.dup
    options = Lrama::OptionParser.parse(argv)
    ['fresh', entry.fetch('name'), before, argv, snapshot(options), stream_observation(options.y)]
  end
end

def reuse_observations
  JSON.parse(File.read('spec/fixtures/cli_lifecycle/lifecycle.json')).map do |scenario|
    parser = Lrama::OptionParser.new
    streams = []
    previous_options = nil
    previous_define = nil
    previous_stream = nil
    steps = scenario.fetch('steps').each_with_index.map do |raw_argv, index|
      argv = expand(raw_argv)
      before = argv.dup
      options = parser.parse(argv)
      y = options.y
      label =
        if y.equal?(STDIN)
          'stdin'
        else
          found = streams.index { |stream| stream.equal?(y) }
          unless found
            found = streams.size
            streams << y
          end
          found
        end
      options_same = previous_options ? options.equal?(previous_options) : false
      define_same = previous_define ? options.define.equal?(previous_define) : false
      stream_same = previous_stream ? y.equal?(previous_stream) : false
      record = ['step', index, before, argv, options_same, define_same, label, stream_same, snapshot(options)]
      previous_options = options
      previous_define = options.define
      previous_stream = y
      record
    end
    stream_records = streams.each_with_index.map do |stream, index|
      closed = stream.closed?
      content = stream.read
      stream.close
      [index, false, closed, content, stream.closed?]
    end
    stream_records.unshift(['stdin', true, STDIN.closed?, nil, STDIN.closed?])
    ['reuse', scenario.fetch('name'), steps, stream_records]
  end
end

def grammar_observations
  JSON.parse(File.read('spec/fixtures/cli_lifecycle/grammar.json')).map do |entry|
    argv = expand(entry.fetch('argv'))
    before = argv.dup
    options = Lrama::OptionParser.parse(argv)
    initial = options.define.to_a
    grammar = Lrama::Parser.new(entry.fetch('source'), 'virtual.y', false, false, options.define).parse
    same = grammar.define.equal?(options.define)
    parsed = grammar.define.to_a
    ielr = grammar.ielr_defined?
    options.define['after_option'] = 'from-option'
    grammar.define['after_grammar'] = nil
    [
      'grammar', entry.fetch('name'), before, argv, initial, same, parsed, ielr,
      grammar.define.to_a, options.define.to_a, grammar.define.equal?(options.define)
    ]
  end
end

def error_record(name, raw_argv)
  argv = expand(raw_argv)
  begin
    options = Lrama::OptionParser.parse(argv)
    [name, 'ok', snapshot(options), stream_observation(options.y), argv]
  rescue SystemExit => ex
    [name, 'exit', ex.class.name, ex.status, argv]
  rescue Exception => ex
    [name, 'error', ex.class.name, ex.message, argv]
  end
end

def exit_record(name, raw_argv)
  argv = expand(raw_argv)
  old_stderr = $stderr
  $stderr = StringIO.new
  result =
    begin
      Lrama::OptionParser.parse(argv)
      [name, 'ok', argv]
    rescue SystemExit => ex
      [name, 'exit', ex.class.name, ex.status, $stderr.string, argv]
    rescue Exception => ex
      [name, 'error', ex.class.name, ex.message, argv]
    end
  $stderr = old_stderr
  result
end

def boundary_observations
  observations = []
  argv = expand(["#{ROOT}/input.y"])
  options = Lrama::OptionParser.parse(argv)
  observations << ['defaults-file', snapshot(options), stream_observation(options.y)]
  options = Lrama::OptionParser.parse(['-', 'virtual.y'])
  observations << ['defaults-named-stdin', snapshot(options), stream_observation(options.y)]
  observations << error_record('missing-file', ["#{ROOT}/missing.y"])
  observations << exit_record('missing-grammar', [])
  observations << exit_record('stdin-missing-name', ['-'])
  observations << error_record('invalid-option', ['--nope', '-', 'virtual.y'])
  observations << error_record('missing-option', ['-r'])
  observations << error_record('invalid-after-consumption', ['--locations', '--header=', '--nope', '-', 'virtual.y'])
  observations << error_record('missing-after-empty-optional', ['--header=', '--output'])
  observations << error_record('invalid-report', ['--report=bogus', '-', 'virtual.y'])
  observations << error_record('invalid-trace', ['--trace=bogus', '-', 'virtual.y'])
  observations << error_record('invalid-profile', ['--profile=bogus', '-', 'virtual.y'])
  observations << error_record('cst', ['--cst', '-', 'virtual.y'])
  observations << error_record('empty-csv-report', ['--report=,states,', '-', 'virtual.y'])
  observations << error_record('empty-csv-trace', ['--trace=,time,', '-', 'virtual.y'])
  observations
end

setup_files
if ARGV.include?('--boundaries')
  puts boundary_observations.map(&:to_json)
  exit
end

observations = fresh_observations + reuse_observations + grammar_observations
if ARGV.include?('--receipt')
  abort 'Source CLI option/lifecycle contracts changed' unless observations.map(&:to_json) == File.readlines('spec/fixtures/cli_lifecycle/oracle.jsonl', chomp: true)
  puts JSON.generate(version: 1, tests: [{id: 'cli-lifecycle-source', collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}])
else
  puts observations.map(&:to_json)
end
