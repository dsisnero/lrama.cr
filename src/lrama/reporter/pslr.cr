module Lrama
  class Reporter
    class Pslr
      def initialize(pslr : Bool = false, **_options)
        @enabled = pslr
      end

      def report(io : IO, states : Lrama::States) : Nil
        return unless @enabled && states.pslr_defined?
        entries = states.pslr_lexical_inadequacies
        candidates = states.lexical_tie_candidates
        return if entries.empty? && candidates.empty?
        unless entries.empty?
          io << "PSLR Lexical Inadequacies\n\n"
          entries.each do |entry|
            io << "    " << entry.description << '\n'
          end
          io << '\n'
        end
        unless candidates.empty?
          io << "Lexical Tie Candidates\n\n"
          candidates.each do |pair|
            io << "    " << pair[0] << ", " << pair[1] << '\n'
          end
          io << '\n'
        end
      end
    end
  end
end
