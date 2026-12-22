require 'json'
require 'stringio'
require 'fileutils'
require File.expand_path('lib/lrama', ARGV.fetch(0, 'lrama'))

ROOT = 'temp/cli-report-contracts'

class DurationProbe
  include Lrama::Tracer::Duration

  def call
    report_duration(:probe) { 42 }
  end
end

class RecordingCommand < Lrama::Command
  attr_reader :events

  def initialize(argv)
    @events = []
    super
  end

  [:read_input, :build_grammar, :merge_stdlib, :prepare_grammar, :compute_status,
   :render_reports, :render_diagram, :render_output].each do |method_name|
    define_method(method_name) do |*args|
      @events << method_name
      super(*args)
    end
  end
  private(*[:read_input, :build_grammar, :merge_stdlib, :prepare_grammar, :compute_status,
            :render_reports, :render_diagram, :render_output])
end

def options_hash(value)
  value.each_with_object({}) { |(key, entry), result| result[key.to_sym] = entry }
end

def option_pairs(options)
  options.map { |key, value| [key.to_s, value] }.sort_by(&:first)
end

def build_states(source)
  grammar = Lrama::Parser.new(source, 'contracts.y').parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new(StringIO.new))
  states.compute
  states.compute_ielr if grammar.ielr_defined?
  [grammar, states]
end

def shared_observations
  fixture = JSON.parse(File.read('spec/fixtures/cli_report_contracts/cases.json'))
  observations = []
  built = fixture['grammars'].map { |name, source| [name, build_states(source)] }.to_h

  fixture['grammars'].each_key do |name|
    grammar, states = built[name]
    fixture['reporter_profiles'].each do |raw_options|
      options = options_hash(raw_options)
      io = StringIO.new
      returned = Lrama::Reporter.new(**options).report(io, states)
      observations << ['reporter', name, option_pairs(raw_options), returned.equal?(states.states), io.string]
    end
  end

  fixture['grammars'].each_key do |name|
    grammar, states = built[name]
    fixture['tracer_profiles'].each do |raw_options|
      options = options_hash(raw_options)
      io = StringIO.new
      tracer = Lrama::Tracer.new(io, **options)
      tracer.trace(grammar)
      tracer.trace_closure(states.states.first)
      tracer.trace_state(states.states.first)
      tracer.trace_state_list_append(0, states.states.first)
      observations << ['tracer', name, option_pairs(raw_options), io.string]
    end
  end

  grammar, states = built['conflict']
  classes = {
    'actions' => Lrama::Tracer::Actions,
    'rules' => Lrama::Tracer::Rules,
    'only_explicit_rules' => Lrama::Tracer::OnlyExplicitRules,
    'closure' => Lrama::Tracer::Closure,
    'state' => Lrama::Tracer::State,
  }
  fixture['subtraces'].each do |entry|
    options = options_hash(entry.fetch('options'))
    io = StringIO.new
    tracer = classes.fetch(entry.fetch('class')).new(io, **options)
    case entry.fetch('operation')
    when 'grammar'
      tracer.trace(grammar)
    when 'state'
      tracer.trace(states.states.first)
    when 'state-and-list'
      tracer.trace(states.states.first)
      tracer.trace_list_append(3, states.states.first)
    else
      raise "Unknown operation #{entry.fetch('operation')}"
    end
    observations << ['subtrace', entry.fetch('name'), entry.fetch('class'), option_pairs(entry.fetch('options')), io.string]
  end

  io = StringIO.new
  logger = Lrama::Logger.new(io)
  returned = [
    logger.line_break.equal?(io),
    logger.trace('hello').equal?(io),
    logger.warn('careful').equal?(io),
    logger.error('bad').equal?(io),
  ]
  observations << ['logger', io.string, returned]

  fixture['command_cases'].each do |entry|
    directory = "#{ROOT}/command/#{entry.fetch('name')}"
    FileUtils.mkdir_p(directory)
    input = "#{directory}/grammar.y"
    output = "#{directory}/parser.out"
    report = "#{directory}/report.output"
    diagram = "#{directory}/diagram.html"
    File.write(input, entry.fetch('source'))
    File.write(output, "existing output\n")
    [report, diagram].each { |path| File.delete(path) if File.exist?(path) }
    arguments = entry.fetch('args').map do |arg|
      arg.gsub('{report}', report).gsub('{diagram}', diagram)
    end + ['-o', output]
    stdin = entry.fetch('stdin', false)
    stdin_closed = nil
    if stdin
      original = STDIN.dup
      STDIN.reopen(File.open(input))
      arguments += ['-', 'virtual.y']
      command = RecordingCommand.new(arguments)
      returned = command.run
      stdin_closed = STDIN.closed?
      STDIN.reopen(original)
      original.close
    else
      arguments += [input]
      command = RecordingCommand.new(arguments)
      returned = command.run
    end
    report_text = File.exist?(report) ? File.read(report) : nil
    observations << [
      'command', entry.fetch('name'), command.events, returned.nil?,
      File.read(output) != "existing output\n", report_text, stdin_closed
    ]
  end

  probe = DurationProbe.new
  observations << ['duration-return', probe.call, Lrama::Tracer::Duration.enabled?]
  Lrama::Tracer.new(StringIO.new, time: false).enable_duration
  observations << ['duration-disabled', Lrama::Tracer::Duration.enabled?]
  Lrama::Tracer.new(StringIO.new, time: true).enable_duration
  observations << ['duration-enabled', Lrama::Tracer::Duration.enabled?]
  Lrama::Tracer.new(StringIO.new, time: false).enable_duration
  observations << ['duration-retained', Lrama::Tracer::Duration.enabled?]

  observations
end

def boundary_observations
  fixture = JSON.parse(File.read('spec/fixtures/cli_report_contracts/cases.json'))
  observations = []
  grammar, states = build_states(fixture.fetch('grammars').fetch('conflict'))

  io = StringIO.new
  Lrama::Tracer.new(io, only_explicit_rules: true).trace(grammar)
  observations << ['tracer-alias', io.string]

  observations << ['profile-call-stack-disabled', 'ok', Lrama::Reporter::Profile::CallStack.report(false) { 'block' }]
  observations << ['profile-memory-disabled', 'ok', Lrama::Reporter::Profile::Memory.report(false) { 'block' }]

  directory = "#{ROOT}/boundary"
  FileUtils.mkdir_p(directory)

  input = "#{directory}/conflict.y"
  output = "#{directory}/conflict.out"
  File.write(input, "%expect 0\n%%\nstart: start start | 'a';\n")
  File.write(output, "existing output\n")
  observations << begin
    Lrama::Command.new(['-o', output, input]).run
    ['command-conflict', 'ok', File.read(output) != "existing output\n"]
  rescue SystemExit => ex
    ['command-conflict', 'exit', ex.class.name, ex.status, File.read(output) != "existing output\n"]
  rescue => ex
    ['command-conflict', 'error', ex.class.name, ex.message, File.read(output) != "existing output\n"]
  end

  input = "#{directory}/header.y"
  output = "#{directory}/header.out"
  header = "#{directory}/header.h"
  File.write(input, "%token A\n%%\nstart: A;\n")
  File.write(output, "existing output\n")
  File.delete(header) if File.exist?(header)
  observations << begin
    Lrama::Command.new(['-H', '-o', output, input]).run
    ['command-header', 'ok', File.read(output) != "existing output\n", File.exist?(header), File.exist?(header) && File.size(header) > 0]
  rescue => ex
    ['command-header', 'error', ex.class.name, ex.message, File.read(output) != "existing output\n", File.exist?(header)]
  end

  observations
end

if ARGV.include?('--boundaries')
  puts boundary_observations.map(&:to_json)
  exit
end

observations = shared_observations
if ARGV.include?('--receipt')
  abort 'Source CLI report contracts changed' unless observations.map(&:to_json) == File.readlines('spec/fixtures/cli_report_contracts/oracle.jsonl', chomp: true)
  puts JSON.generate(version: 1, tests: [{id: 'cli-report-source', collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}])
else
  puts observations.map(&:to_json)
end
