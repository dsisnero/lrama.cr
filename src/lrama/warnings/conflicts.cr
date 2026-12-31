module Lrama
  class Warnings
    class Conflicts
      def initialize(@logger : Logger, @warnings : Bool, @counterexamples : Bool = false)
      end

      def warn(states : States)
        return unless @warnings || @counterexamples
        return if states.sr_conflicts_count == 0 && states.rr_conflicts_count == 0

        if @warnings && states.sr_conflicts_count > 0
          @logger.warn("shift/reduce conflicts: #{states.sr_conflicts_count} found")
        end

        if @warnings && states.rr_conflicts_count > 0
          @logger.warn("reduce/reduce conflicts: #{states.rr_conflicts_count} found")
        end
        if @counterexamples
          first = true
          states.states.each do |state|
            next unless state.has_conflicts?
            states.counterexamples_for(state).each do |example|
              @logger.line_break if first
              first = false
              @logger.warn("#{example.conflict_description} [-Wcounterexamples]")
              example.each_line { |line| @logger.trace("  #{line}") }
            end
          end
        else
          @logger.note("rerun with option '-Wcounterexamples' to generate conflict counterexamples")
        end
      end
    end
  end
end
