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

def build(source)
  grammar = Lrama::Parser.new(source, 'diagnostics.y').parse
  grammar.prepare
  grammar.validate!
  states = Lrama::States.new(grammar, Lrama::Tracer.new(StringIO.new))
  states.compute
  [grammar, states]
end

def snapshot(grammar)
  [grammar.parameterized_rules.map(&:to_s), grammar.parameterized_resolver.redefined_rules.map(&:to_s),
   grammar.precedences.map { |prec| [prec.symbol&.name, prec.lineno, prec.used_by?] }]
end

def components(grammar, states, enabled)
  logger = RecordingLogger.new(StringIO.new)
  [[:TokenRedeclarations, [grammar]], [:Conflicts, [states]], [:ImplicitEmpty, [grammar]],
   [:MixedReferences, [grammar]], [:NameConflicts, [grammar]], [:RedefinedRules, [grammar]],
   [:Required, [grammar]], [:UselessPrecedence, [grammar, states]]].map do |name, args|
    logger.messages.clear
    init = name == :TokenRedeclarations ? [logger] : [logger, enabled]
    Lrama::Warnings.const_get(name).new(*init).warn(*args)
    logger.messages.dup
  end
end

JSON.parse(File.read('spec/fixtures/diagnostics/cases.json')).each do |entry|
  [false, true].each do |ielr|
    grammar, states = build(entry['source'])
    states.compute_ielr if ielr
    before = snapshot(grammar)
    [false, true].each do |enabled|
      separate = components(grammar, states, enabled)
      output = StringIO.new
      logger = RecordingLogger.new(output)
      warning = Lrama::Warnings.new(logger, enabled)
      warning.warn(grammar, states)
      messages = logger.messages.dup
      rendered = output.string.dup
      warning.warn(grammar, states)
      puts [entry['name'], ielr, enabled, before, separate, messages, rendered,
            separate.flatten == messages, logger.messages == messages + messages, before == snapshot(grammar)].to_json
    end
  end
end

[false, true].each do |enabled|
  grammar, states = build("%token NUM\n%rule aliased(X): X;\n%%\nstart: NUM;\n")
  grammar.terms.find { |term| term.name == 'NUM' }.alias_name = 'aliased'
  logger = RecordingLogger.new(StringIO.new)
  Lrama::Warnings::NameConflicts.new(logger, enabled).warn(grammar)
  puts ['synthetic-terminal-alias', enabled, logger.messages].to_json
end
