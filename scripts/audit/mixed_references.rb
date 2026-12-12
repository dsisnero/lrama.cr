require 'json'
require 'stringio'
require_relative '../../lrama/lib/lrama'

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
  grammar.rules.map do |rule|
    code = rule.token_code
    [rule.id, rule.as_comment, rule.original_rule&.id, code&.s_value,
     code&.references&.map do |ref|
       [ref.type.to_s, ref.name, ref.number, ref.index, ref.ex_tag&.s_value,
        ref.first_column, ref.last_column]
     end]
  end
end

JSON.parse(File.read('spec/fixtures/mixed_references/cases.json')).each do |entry|
  grammar = Lrama::Parser.new(entry['source'], 'mixed.y').parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new(Lrama::Logger.new))
  states.compute
  before = snapshot(grammar)
  [false, true].each do |enabled|
    output = StringIO.new
    logger = RecordingLogger.new(output)
    warning = Lrama::Warnings::MixedReferences.new(logger, enabled)
    warning.warn(grammar)
    messages = logger.messages.dup
    rendered = output.string.dup
    warning.warn(grammar)
    dispatch_output = StringIO.new
    dispatch = RecordingLogger.new(dispatch_output)
    Lrama::Warnings.new(dispatch, enabled).warn(grammar, states)
    puts [entry['name'], enabled, messages, rendered, before,
          logger.messages == messages + messages, snapshot(grammar) == before,
          dispatch.messages, dispatch_output.string].to_json
  end
end

def build(source)
  grammar = Lrama::Parser.new(source, 'mixed.y').parse
  grammar.prepare
  grammar.validate!
  grammar
end

grammar = build("%token NUM\n%%\nexpr: NUM[left] { $1; $left; };\n")
template = grammar.rules.last
first = Lrama::Grammar::Rule.new(lhs: template.lhs, rhs: template.rhs, token_code: template.token_code)
second = Lrama::Grammar::Rule.new(lhs: template.lhs, rhs: template.rhs, token_code: template.token_code)
# A rules-only harness avoids mutating the source prepared frozen rule array.
grammar = Struct.new(:rules).new([first, second])
output = StringIO.new
logger = RecordingLogger.new(output)
Lrama::Warnings::MixedReferences.new(logger, true).warn(grammar)
puts ['equal-distinct-rules', first == second, first.equal?(second), logger.messages, output.string].to_json

grammar = build("%token NUM\n%%\nexpr: NUM[left] { $1; } | NUM[right] NUM { $right; };\n")
first_action, second_action = grammar.rules.select(&:token_code)
first_original = Lrama::Grammar::Rule.new(lhs: first_action.lhs, rhs: first_action.rhs)
second_original = Lrama::Grammar::Rule.new(lhs: first_action.lhs, rhs: first_action.rhs)
first_action.original_rule = first_original
[second_original, first_original].each_with_index do |original, index|
  second_action.original_rule = original
  output = StringIO.new
  logger = RecordingLogger.new(output)
  Lrama::Warnings::MixedReferences.new(logger, true).warn(grammar)
  puts ['original-rule-identity', index, first_original == second_original, logger.messages, output.string].to_json
end
