module Lrama
  class Warnings
    class OnErrorReduce
      def initialize(@logger : Logger, @warnings : Bool)
      end

      def warn(grammar : Grammar, states : States)
        return unless @warnings
        return if grammar.on_error_reduces.empty?

        selected = Set(Grammar::Symbol).new
        states.states.each do |state|
          next unless rule = state.on_error_reduce_rule
          if lhs = rule.lhs
            selected.add(lhs)
          end
        end

        reported = Set(String).new
        grammar.on_error_reduces.each do |declaration|
          symbol = grammar.symbols_resolver.find_symbol_by_id(declaration.id)
          next unless symbol
          next if selected.includes?(symbol)
          next unless reported.add?(symbol.name)
          @logger.warn("on_error_reduce symbol #{symbol.name} (line: #{declaration.location.first_line}) is never used to select an error reduction.")
        end
      end
    end
  end
end
