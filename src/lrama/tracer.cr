require "./tracer/actions"
require "./tracer/closure"
require "./tracer/duration"
require "./tracer/only_explicit_rules"
require "./tracer/rules"
require "./tracer/state"

module Lrama
  class Tracer
    def initialize(@io : IO? = nil, @options : Hash(Symbol, Bool) = {} of Symbol => Bool, **named_options)
      unless named_options.empty?
        @options = {} of Symbol => Bool
        named_options.each { |key, value| @options[key] = value.as(Bool) }
      end

      io = @io || IO::Memory.new
      only_explicit = (@options[:only_explicit]? || @options[:only_explicit_rules]?) == true
      @only_explicit_rules = OnlyExplicitRules.new(io, only_explicit: only_explicit)
      @rules = Rules.new(io, rules: @options[:rules]? == true, only_explicit: only_explicit)
      @actions = Actions.new(io, actions: @options[:actions]? == true)
      @closure = Closure.new(io, automaton: @options[:automaton]? == true, closure: @options[:closure]? == true)
      @state = State.new(io, automaton: @options[:automaton]? == true, closure: @options[:closure]? == true)
    end

    def trace(grammar : Grammar)
      @only_explicit_rules.trace(grammar)
      @rules.trace(grammar)
      @actions.trace(grammar)
    end

    def trace_closure(state : Lrama::State)
      @closure.trace(state)
    end

    def trace_state(state : Lrama::State)
      @state.trace(state)
    end

    def trace_state_list_append(state_count : Int32, state : Lrama::State)
      @state.trace_list_append(state_count, state)
    end

    def enable_duration
      Duration.enable if @options[:time]? == true
    end
  end
end
