require "../../src/lrama"
require "json"

module DiagnosticCases
  class Logger < Lrama::Logger
    getter messages = [] of String

    def warn(message : String)
      messages << message
      super
    end
  end

  def self.build(text : String)
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("diagnostics.y", text))).parse
    grammar.prepare
    grammar.validate!
    states = Lrama::States.new(grammar)
    states.compute
    {grammar, states}
  end

  def self.components(grammar : Lrama::Grammar, states : Lrama::States, enabled : Bool)
    output = IO::Memory.new
    logger = Logger.new(output)
    Lrama::Warnings::TokenRedeclarations.new(logger).warn(grammar)
    token = logger.messages.dup
    logger.messages.clear
    Lrama::Warnings::Conflicts.new(logger, enabled).warn(states)
    conflicts = logger.messages.dup
    logger.messages.clear
    Lrama::Warnings::ImplicitEmpty.new(logger, enabled).warn(grammar)
    empty = logger.messages.dup
    logger.messages.clear
    Lrama::Warnings::MixedReferences.new(logger, enabled).warn(grammar)
    mixed = logger.messages.dup
    logger.messages.clear
    Lrama::Warnings::NameConflicts.new(logger, enabled).warn(grammar)
    names = logger.messages.dup
    logger.messages.clear
    Lrama::Warnings::RedefinedRules.new(logger, enabled).warn(grammar)
    redefined = logger.messages.dup
    logger.messages.clear
    Lrama::Warnings::Required.new(logger, enabled).warn(grammar)
    required = logger.messages.dup
    logger.messages.clear
    Lrama::Warnings::UselessPrecedence.new(logger, enabled).warn(grammar, states)
    [token, conflicts, empty, mixed, names, redefined, required, logger.messages.dup]
  end
end
