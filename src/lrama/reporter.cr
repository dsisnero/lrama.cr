require "./reporter/conflicts"
require "./reporter/errors"
require "./reporter/grammar"
require "./reporter/ielr"
require "./reporter/precedences"
require "./reporter/pslr"
require "./reporter/rules"
require "./reporter/states"
require "./reporter/terms"
require "./tracer/duration"

module Lrama
  class Reporter
    include Tracer::Duration

    # ameba:disable Metrics/CyclomaticComplexity
    def initialize(@options : Hash(Symbol, Bool) = {} of Symbol => Bool, **named_options)
      unless named_options.empty?
        @options = {} of Symbol => Bool
        named_options.each { |key, value| @options[key] = value.as(Bool) }
      end

      @rules = Rules.new(@options[:rules]? || false)
      @terms = Terms.new(@options[:terms]? || false)
      @conflicts = Conflicts.new
      @errors = Errors.new(@options[:errors]? || false)
      @precedences = Precedences.new
      @grammar = Grammar.new(@options[:grammar]? || false)
      @ielr = Ielr.new(@options[:ielr]? || false)
      @pslr = Pslr.new(@options[:pslr]? || false, @options[:states]? || false)
      @states = States.new(
        @options[:itemsets]? || false,
        @options[:lookaheads]? || false,
        @options[:solved]? || false,
        @options[:counterexamples]? || false,
        @options[:verbose]? || false
      )
    end

    def report(io, states)
      report_duration(:report) do
        report_duration(:report_rules) { @rules.report(io, states) }
        report_duration(:report_terms) { @terms.report(io, states) }
        report_duration(:report_conflicts) { @conflicts.report(io, states) }
        report_duration(:report_errors) { @errors.report(io, states) }
        report_duration(:report_precedences) { @precedences.report(io, states) }
        report_duration(:report_grammar) { @grammar.report(io, states) }
        report_duration(:report_ielr) { @ielr.report(io, states) }
        report_duration(:report_pslr) { @pslr.report(io, states) }
        report_duration(:report_states) { @states.report(io, states, ielr: states.ielr_defined? || states.pslr_defined?) }
      end
    end
  end
end
