require 'json'
require 'stringio'
source = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path('../../lrama', __dir__)
require File.join(source, 'lib/lrama')

class RecordingLogger < Lrama::Logger
  attr_reader :messages
  def initialize(output)
    super
    @messages = []
  end
  def warn(message)
    messages << message
    super
  end
end

def snapshot(grammar)
  grammar.rule_builders.map do |builder|
    location = builder.lhs_location
    [builder.lhs&.name, builder.lhs_alias_name, builder.line,
     location && [location.first_line, location.first_column, location.last_line, location.last_column],
     builder.rhs.map { |node| node.class.name }, builder.action&.code&.s_value]
  end
end

JSON.parse(File.read('spec/fixtures/implicit_empty/cases.json')).each do |entry|
  [false, true].each do |prepared|
    grammar = Lrama::Parser.new(entry['source'], 'empty.y').parse
    if prepared
      grammar.prepare
      grammar.validate!
      states = Lrama::States.new(grammar, Lrama::Tracer.new(StringIO.new))
      states.compute
    else
      states = nil
    end
    before = snapshot(grammar)
    rules = grammar.rules.map { |rule| [rule.id, rule.as_comment, rule.original_rule&.id] }
    [false, true].each do |enabled|
      output = StringIO.new
      logger = RecordingLogger.new(output)
      warning = Lrama::Warnings::ImplicitEmpty.new(logger, enabled)
      warning.warn(grammar)
      messages = logger.messages.dup
      rendered = output.string.dup
      warning.warn(grammar)
      dispatch_output = StringIO.new
      dispatch = RecordingLogger.new(dispatch_output)
      Lrama::Warnings.new(dispatch, enabled).warn(grammar, states) if states
      puts [entry['name'], prepared, enabled, before, rules, messages, rendered,
            logger.messages == messages + messages, snapshot(grammar) == before,
            dispatch.messages, dispatch_output.string].to_json
    end
  end
end
