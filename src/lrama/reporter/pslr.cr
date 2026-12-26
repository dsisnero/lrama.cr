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
        accepts = states.scanner_accepts
        return if entries.empty? && candidates.empty? && accepts.nil?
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
        report_scanner_metrics(io, states, accepts) if accepts
      end

      private def report_scanner_metrics(io : IO, states : Lrama::States, accepts : Lrama::ScannerAccepts) : Nil
        split_cores, split_states = split_metrics(states)
        io << "PSLR Scanner Metrics\n\n"
        io << "    parser states: " << accepts.parser_state_count << '\n'
        io << "    distinct profiles: " << accepts.distinct_profile_count << '\n'
        io << "    scanner FSA states: " << accepts.scanner_fsa_state_count << '\n'
        io << "    accepting columns: " << accepts.column_count << '\n'
        io << "    defined cells: " << accepts.defined_count << '\n'
        io << "    undefined cells: " << accepts.undefined_count << '\n'
        io << "    token cells: " << accepts.token_count << '\n'
        io << "    layout cells: " << accepts.layout_count << '\n'
        io << "    skip cells: " << accepts.skip_count << '\n'
        io << "    fallback cells: " << accepts.fallback_count << '\n'
        io << "    complete conflicts: " << accepts.conflicts.size << '\n'
        io << "    split cores: " << split_cores << '\n'
        io << "    split states: " << split_states << '\n'
        io << '\n'
      end

      private def split_metrics(states : Lrama::States) : Tuple(Int32, Int32)
        groups = Set(Array(Int32)).new
        states.states.each do |state|
          ids = state.ielr_isocores.map(&.id)
          ids.sort!
          groups.add(ids) if ids.size > 1
        end
        {groups.size, groups.sum(&.size)}
      end
    end
  end
end
