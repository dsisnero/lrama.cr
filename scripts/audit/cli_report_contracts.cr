require "json"
require "file_utils"
require "../../src/lrama"

ROOT = "temp/cli-report-contracts"

private class DurationProbe
  include Lrama::Tracer::Duration

  def call
    report_duration(:probe) { 42 }
  end
end

private class RecordingCommand < Lrama::Command
  getter events = [] of Symbol

  private def read_input : String
    events << :read_input
    super
  end

  private def build_grammar(text : String)
    events << :build_grammar
    super
  end

  private def merge_stdlib(grammar : Lrama::Grammar)
    events << :merge_stdlib
    super
  end

  private def prepare_grammar(grammar : Lrama::Grammar)
    events << :prepare_grammar
    super
  end

  private def compute_status(grammar : Lrama::Grammar)
    events << :compute_status
    super
  end

  private def render_reports(states : Lrama::States)
    events << :render_reports
    super
  end

  private def render_diagram(grammar : Lrama::Grammar)
    events << :render_diagram
    super
  end

  private def render_output(tables : Lrama::Generator::Crystal::Tables, grammar : Lrama::Grammar)
    events << :render_output
    super
  end
end

private def option_symbol(key : String) : Symbol
  case key
  when "grammar"            then :grammar
  when "rules"              then :rules
  when "terms"              then :terms
  when "ielr"               then :ielr
  when "states"             then :states
  when "itemsets"           then :itemsets
  when "lookaheads"         then :lookaheads
  when "solved"             then :solved
  when "verbose"            then :verbose
  when "counterexamples"    then :counterexamples
  when "unknown"            then :unknown
  when "actions"            then :actions
  when "only_explicit"      then :only_explicit
  when "only_explicit_rules" then :only_explicit_rules
  when "automaton"          then :automaton
  when "closure"            then :closure
  else                           raise "Unknown option key #{key}"
  end
end

private def options_hash(value : JSON::Any) : Hash(Symbol, Bool)
  result = {} of Symbol => Bool
  value.as_h.each { |key, entry| result[option_symbol(key)] = entry.as_bool }
  result
end

private def option_pairs(options : Hash(Symbol, Bool)) : Array(Tuple(String, Bool))
  options.map { |key, value| {key.to_s, value} }.sort_by { |pair| pair[0] }
end

private def option_pairs(value : JSON::Any)
  pairs = [] of Tuple(String, Bool)
  value.as_h.each { |key, entry| pairs << {key, entry.as_bool} }
  pairs.sort_by { |pair| pair[0] }
end

private def build_states(source : String)
  grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("contracts.y", source))).parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new(IO::Memory.new))
  states.compute
  states.compute_ielr if grammar.ielr_defined?
  {grammar, states}
end

private def shared_observations : Array(String)
  fixture = JSON.parse(File.read("spec/fixtures/cli_report_contracts/cases.json"))
  observations = [] of String
  grammars = fixture["grammars"].as_h
  built = {} of String => Tuple(Lrama::Grammar, Lrama::States)
  grammars.each { |name, source| built[name] = build_states(source.as_s) }

  grammars.each_key do |name|
    grammar, states = built[name]
    fixture["reporter_profiles"].as_a.each do |raw_options|
      options = options_hash(raw_options)
      io = IO::Memory.new
      returned = Lrama::Reporter.new(options).report(io, states)
      observations << {"reporter", name, option_pairs(raw_options), returned.same?(states.states), io.to_s}.to_json
    end
  end

  grammars.each_key do |name|
    grammar, states = built[name]
    fixture["tracer_profiles"].as_a.each do |raw_options|
      options = options_hash(raw_options)
      io = IO::Memory.new
      tracer = Lrama::Tracer.new(io, options)
      tracer.trace(grammar)
      tracer.trace_closure(states.states.first)
      tracer.trace_state(states.states.first)
      tracer.trace_state_list_append(0, states.states.first)
      observations << {"tracer", name, option_pairs(raw_options), io.to_s}.to_json
    end
  end

  grammar, states = built["conflict"]
  fixture["subtraces"].as_a.each do |entry|
    options = options_hash(entry["options"])
    io = IO::Memory.new
    tracer =
      case entry["class"].as_s
      when "actions"
        Lrama::Tracer::Actions.new(io, actions: options[:actions]? || false, ignored: true)
      when "rules"
        Lrama::Tracer::Rules.new(io, rules: options[:rules]? || false, only_explicit: options[:only_explicit]? || false, ignored: true)
      when "only_explicit_rules"
        Lrama::Tracer::OnlyExplicitRules.new(io, only_explicit: options[:only_explicit]? || false, ignored: true)
      when "closure"
        Lrama::Tracer::Closure.new(io, automaton: options[:automaton]? || false, closure: options[:closure]? || false, ignored: true)
      when "state"
        Lrama::Tracer::State.new(io, automaton: options[:automaton]? || false, closure: options[:closure]? || false, ignored: true)
      else
        raise "Unknown class #{entry["class"].as_s}"
      end
    case entry["operation"].as_s
    when "grammar"
      tracer.as(Lrama::Tracer::Actions | Lrama::Tracer::Rules | Lrama::Tracer::OnlyExplicitRules).trace(grammar)
    when "state"
      tracer.as(Lrama::Tracer::Closure | Lrama::Tracer::State).trace(states.states.first)
    when "state-and-list"
      state_tracer = tracer.as(Lrama::Tracer::State)
      state_tracer.trace(states.states.first)
      state_tracer.trace_list_append(3, states.states.first)
    else
      raise "Unknown operation #{entry["operation"].as_s}"
    end
    observations << {"subtrace", entry["name"].as_s, entry["class"].as_s, option_pairs(entry["options"]), io.to_s}.to_json
  end

  io = IO::Memory.new
  logger = Lrama::Logger.new(io)
  returned = [
    logger.line_break.same?(io),
    logger.trace("hello").same?(io),
    logger.warn("careful").same?(io),
    logger.error("bad").same?(io),
  ]
  observations << {"logger", io.to_s, returned}.to_json

  fixture["command_cases"].as_a.each do |entry|
    directory = "#{ROOT}/command/#{entry["name"].as_s}"
    Dir.mkdir_p(directory)
    input = "#{directory}/grammar.y"
    output = "#{directory}/parser.out"
    report = "#{directory}/report.output"
    diagram = "#{directory}/diagram.html"
    File.write(input, entry["source"].as_s)
    File.write(output, "existing output\n")
    [report, diagram].each { |path| File.delete(path) if File.exists?(path) }
    arguments = entry["args"].as_a.map do |arg|
      arg.as_s.gsub("{report}", report).gsub("{diagram}", diagram)
    end + ["-o", output]
    stdin = entry["stdin"]?.try(&.as_bool) || false
    stdin_closed = nil.as(Bool?)
    if stdin
      original = STDIN.dup
      STDIN.reopen(File.open(input))
      arguments += ["-", "virtual.y"]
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
    report_text = File.exists?(report) ? File.read(report) : nil
    observations << {
      "command", entry["name"].as_s, command.events, returned.nil?,
      File.read(output) != "existing output\n", report_text, stdin_closed,
    }.to_json
  end

  probe = DurationProbe.new
  observations << {"duration-return", probe.call, Lrama::Tracer::Duration.enabled?}.to_json
  Lrama::Tracer.new(IO::Memory.new, time: false).enable_duration
  observations << {"duration-disabled", Lrama::Tracer::Duration.enabled?}.to_json
  Lrama::Tracer.new(IO::Memory.new, time: true).enable_duration
  observations << {"duration-enabled", Lrama::Tracer::Duration.enabled?}.to_json
  Lrama::Tracer.new(IO::Memory.new, time: false).enable_duration
  observations << {"duration-retained", Lrama::Tracer::Duration.enabled?}.to_json

  observations
end

private def boundary_observations : Array(String)
  fixture = JSON.parse(File.read("spec/fixtures/cli_report_contracts/cases.json"))
  observations = [] of String
  grammar, _ = build_states(fixture["grammars"]["conflict"].as_s)

  io = IO::Memory.new
  Lrama::Tracer.new(io, only_explicit_rules: true).trace(grammar)
  observations << {"tracer-alias", io.to_s}.to_json

  observations << {"profile-call-stack-disabled", "unsupported"}.to_json
  observations << {"profile-memory-disabled", "unsupported"}.to_json

  directory = "#{ROOT}/boundary"
  Dir.mkdir_p(directory)

  input = "#{directory}/conflict.y"
  output = "#{directory}/conflict.out"
  File.write(input, "%expect 0\n%%\nstart: start start | 'a';\n")
  File.write(output, "existing output\n")
  observations << begin
    Lrama::Command.new(["-o", output, input], IO::Memory.new, IO::Memory.new).run
    {"command-conflict", "ok", File.read(output) != "existing output\n"}.to_json
  rescue ex
    {"command-conflict", "error", ex.class.name, ex.message, File.read(output) != "existing output\n"}.to_json
  end

  input = "#{directory}/header.y"
  output = "#{directory}/header.out"
  header = "#{directory}/header.h"
  File.write(input, "%token A\n%%\nstart: A;\n")
  File.write(output, "existing output\n")
  File.delete(header) if File.exists?(header)
  observations << begin
    Lrama::Command.new(["-H", "-o", output, input], IO::Memory.new, IO::Memory.new).run
    {"command-header", "ok", File.read(output) != "existing output\n", File.exists?(header)}.to_json
  rescue ex
    {"command-header", "error", ex.class.name, ex.message, File.read(output) != "existing output\n", File.exists?(header)}.to_json
  end

  observations
end

Dir.mkdir_p(ROOT)
if ARGV.includes?("--boundaries")
  puts boundary_observations.join('\n')
  exit
end

observations = shared_observations
if ARGV.includes?("--receipt")
  raise "Native CLI report contracts changed" unless observations == File.read_lines("spec/fixtures/cli_report_contracts/oracle.jsonl")
  check_id = {% if flag?(:use_logos_lexer) %} "cli-report-logos" {% else %} "cli-report-native" {% end %}
  puts({version: 1, tests: [{id: check_id, collected: observations.size, executed: observations.size, passed: observations.size, skipped: 0}]}.to_json)
else
  puts observations.join('\n')
end
