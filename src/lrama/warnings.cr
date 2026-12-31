require "./warnings/conflicts"
require "./warnings/implicit_empty"
require "./warnings/mixed_references"
require "./warnings/name_conflicts"
require "./warnings/redefined_rules"
require "./warnings/required"
require "./warnings/token_redeclarations"
require "./warnings/useless_precedence"

module Lrama
  class Warnings
    def initialize(@logger : Logger, @warnings : Bool, warning_opts = {} of Symbol => Bool)
      counterexamples = warning_opts[:counterexamples]? || false
      conflict_warnings = warnings || (counterexamples && !warning_opts[:none]?)
      @token_redeclarations_enabled = !warning_opts[:none]?
      @token_redeclarations = TokenRedeclarations.new(logger)
      @conflicts = Conflicts.new(logger, conflict_warnings, counterexamples: counterexamples)
      @implicit_empty = ImplicitEmpty.new(logger, warnings)
      @mixed_references = MixedReferences.new(logger, warnings)
      @name_conflicts = NameConflicts.new(logger, warnings)
      @redefined_rules = RedefinedRules.new(logger, warnings)
      @required = Required.new(logger, warnings)
      @useless_precedence = UselessPrecedence.new(logger, warnings)
    end

    def warn_inline_midrules(grammar : Grammar)
      return unless @warnings
      grammar.parameterized_resolver.inline_midrules.each do |location, name|
        message = "inline rule '#{name}' uses an additional reduction to provide a value or location to a midrule action"
        @logger.warn(location.generate_error_message(message).chomp)
      end
    end

    private def warn_ignored_inline_directives(grammar : Grammar)
      return unless @warnings
      resolver = grammar.parameterized_resolver
      return unless resolver.rules.any? { |rule| rule.inline? && rule.parameters.empty? }
      symbol_names = grammar.symbols.select(&.id.ident?).map(&.name).to_set
      grammar.nodes.each do |node|
        case node
        when Grammar::Node::DestructorDecl, Grammar::Node::PrinterDecl
          warn_inline_handlers(node, resolver, symbol_names)
        when Grammar::Node::TypeDecl, Grammar::Node::NtermDecl
          warn_inline_types(node, resolver, symbol_names)
        end
      end
    end

    private def warn_inline_handlers(node : Grammar::Node::DestructorDecl | Grammar::Node::PrinterDecl, resolver, symbol_names)
      directive = node.is_a?(Grammar::Node::DestructorDecl) ? "%destructor" : "%printer"
      node.ident_or_tags.each do |target|
        name = target.s_value.to_s
        next unless target.is_a?(Lexer::Token::Ident)
        next if symbol_names.includes?(name)
        next unless resolver.find_inline_by_name(name, 0)
        message = "#{directive} for inline rule '#{name}' is ignored because it has no parser symbol"
        @logger.warn((target.location || raise "Directive location missing").generate_error_message(message))
      end
    end

    private def warn_inline_types(node : Grammar::Node::TypeDecl | Grammar::Node::NtermDecl, resolver, symbol_names)
      directive = node.is_a?(Grammar::Node::NtermDecl) ? "%nterm" : "%type"
      node.symbols.each do |symbol|
        name = symbol.id.s_value.to_s
        next unless symbol.id.is_a?(Lexer::Token::Ident)
        next if symbol_names.includes?(name)
        declared_tag = symbol.tag
        rule_tag = resolver.find_inline_by_name(name, 0).try(&.tag)
        next unless declared_tag && rule_tag && declared_tag != rule_tag
        message = "#{directive} #{declared_tag.s_value} for inline rule '#{name}' is ignored because the rule declares #{rule_tag.s_value}"
        @logger.warn((symbol.id.location || raise "Directive location missing").generate_error_message(message))
      end
    end

    def warn(grammar : Grammar, states : States)
      @token_redeclarations.warn(grammar) if @token_redeclarations_enabled
      @conflicts.warn(states)
      @implicit_empty.warn(grammar)
      @mixed_references.warn(grammar)
      @name_conflicts.warn(grammar)
      @redefined_rules.warn(grammar)
      @required.warn(grammar)
      @useless_precedence.warn(grammar, states)
      warn_ignored_inline_directives(grammar)
    end
  end
end
