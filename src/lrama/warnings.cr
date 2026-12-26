require "./warnings/conflicts"
require "./warnings/implicit_empty"
require "./warnings/mixed_references"
require "./warnings/name_conflicts"
require "./warnings/on_error_reduce"
require "./warnings/redefined_rules"
require "./warnings/required"
require "./warnings/token_redeclarations"
require "./warnings/useless_precedence"

module Lrama
  class Warnings
    def initialize(logger : Logger, warnings : Bool)
      @token_redeclarations = TokenRedeclarations.new(logger)
      @conflicts = Conflicts.new(logger, warnings)
      @implicit_empty = ImplicitEmpty.new(logger, warnings)
      @mixed_references = MixedReferences.new(logger, warnings)
      @name_conflicts = NameConflicts.new(logger, warnings)
      @on_error_reduce = OnErrorReduce.new(logger, warnings)
      @redefined_rules = RedefinedRules.new(logger, warnings)
      @required = Required.new(logger, warnings)
      @useless_precedence = UselessPrecedence.new(logger, warnings)
    end

    def warn(grammar : Grammar, states : States)
      @token_redeclarations.warn(grammar)
      @conflicts.warn(states)
      @implicit_empty.warn(grammar)
      @mixed_references.warn(grammar)
      @name_conflicts.warn(grammar)
      @on_error_reduce.warn(grammar, states)
      @redefined_rules.warn(grammar)
      @required.warn(grammar)
      @useless_precedence.warn(grammar, states)
    end
  end
end
