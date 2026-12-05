module Lrama
  class Reporter
    class Conflicts
      def report(io, states)
        report_conflicts(io, states)
      end

      private def report_conflicts(io, states)
        has_conflict = false

        states.states.each do |state|
          messages = [] of String
          sr_count = state.sr_conflicts_count
          rr_count = state.rr_conflicts_count
          messages << "#{sr_count} shift/reduce" if sr_count > 0
          messages << "#{rr_count} reduce/reduce" if rr_count > 0
          next if messages.empty?

          has_conflict = true
          io << "State #{state.id} conflicts: #{messages.join(", ")}\n"
        end

        io << "\n\n" if has_conflict
      end
    end
  end
end
