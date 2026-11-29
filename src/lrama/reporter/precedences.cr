module Lrama
  class Reporter
    class Precedences
      def report(io, states)
        report_precedences(io, states)
      end

      private def report_precedences(io, states)
        used_precedences = states.precedences.select(&.used_by?)
        return if used_precedences.empty?

        io << "Precedences\n\n"

        used_precedences.each do |precedence|
          symbol = precedence.symbol || raise "Precedence symbol not initialized"
          io << "  precedence on #{symbol.display_name} is used to resolve conflict on\n"

          if (uses = precedence.used_by_lalr) && !uses.empty?
            io << "    LALR\n"
            uses.uniq.sort_by!(&.state.id).each do |resolved|
              io << "      state #{resolved.state.id}. #{resolved.report_precedences_message}\n"
            end
            io << "\n"
          end

          if (uses = precedence.used_by_ielr) && !uses.empty?
            io << "    IELR\n"
            uses.uniq.sort_by!(&.state.id).each do |resolved|
              io << "      state #{resolved.state.id}. #{resolved.report_precedences_message}\n"
            end
            io << "\n"
          end
        end

        io << "\n"
      end
    end
  end
end
