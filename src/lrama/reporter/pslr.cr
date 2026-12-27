module Lrama
  class Reporter
    class Pslr
      def initialize(pslr : Bool = false, states : Bool = false, **_options)
        @enabled = pslr
        @show_states = states
      end

      def report(io : IO, states : Lrama::States) : Nil
        return unless @enabled && states.pslr_defined?
        entries = states.pslr_lexical_inadequacies
        candidates = states.lexical_tie_candidates
        accepts = states.scanner_accepts
        report_summary(io, states, accepts)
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
        report_useless_lex_prec(io, states)
        report_context_useless_lex_prec(io, states, accepts) if accepts
        if @show_states && accepts
          report_acceptable_tokens(io, states, accepts)
          report_scanner_accepts(io, states, accepts)
        end
        report_scanner_metrics(io, states, accepts) if accepts
      end

      private def report_summary(io : IO, states : Lrama::States, accepts : Lrama::ScannerAccepts?) : Nil
        total_states = states.states.size
        isocore_ids = states.states.map(&.lalr_isocore.object_id)
        isocore_ids.uniq!
        base_states = isocore_ids.size
        split_states = states.states.count(&.split_state?)
        growth = total_states - base_states
        ratio = base_states.zero? ? nil : total_states.to_f / base_states
        ratio_text = ratio ? "#{ratio.round(2)}x" : "n/a"
        io << "PSLR Summary\n\n"
        io << "    Base states: " << base_states << '\n'
        io << "    Total states: " << total_states << '\n'
        io << "    Split states: " << split_states << '\n'
        io << "    State growth: +" << growth << " (" << ratio_text << ")\n"
        io << "    Token patterns: " << states.lexer_token_pattern_count << '\n'
        io << "    Scanner states: " << (accepts ? accepts.scanner_fsa_state_count : 0) << '\n'
        io << "    Inadequacies: " << states.pslr_lexical_inadequacies.size << '\n'
        io << "    Max states: unbounded\n"
        io << "    Max ratio: unbounded\n"
        io << '\n'
      end

      private def report_acceptable_tokens(io : IO, states : Lrama::States, accepts : Lrama::ScannerAccepts) : Nil
        io << "PSLR Acceptable Tokens (acc with ties and layout)\n\n"
        states.states.each do |state|
          tokens = accepts.profiles[state.id]? || [] of String
          io << "    State " << state.id << ": " << tokens.join(" ") << '\n'
        end
        io << '\n'
      end

      private def report_scanner_accepts(io : IO, states : Lrama::States, accepts : Lrama::ScannerAccepts) : Nil
        accepting_columns = accepts.columns
        io << "PSLR Scanner Accepts\n\n"
        states.states.each do |state|
          cells = [] of String
          accepting_columns.each do |column|
            entry = accepts.entry(state.id, column.lexer_state, column.scanner_state)
            next unless entry
            cells << "#{column.lexer_state}:ss#{column.scanner_state}=>#{entry_label(entry)}"
          end
          next if cells.empty?
          io << "    State " << state.id << ": " << cells.join(" ") << '\n'
        end
        if accepts.path_dependent_fallback?
          io << "    Fallback: starts in profile 0\n"
          accepts.lexer_states.each do |lexer_state|
            accepts.fallback_profile_count(lexer_state).times do |profile_id|
              cells = [] of String
              accepting_columns.each do |column|
                next unless column.lexer_state == lexer_state
                transition = accepts.fallback_profile_transition(lexer_state, profile_id, column.scanner_state)
                next unless transition
                next_profile, entry = transition
                label = entry ? entry_label(entry) : "keep"
                cells << "ss#{column.scanner_state}=>#{label} (profile #{next_profile})"
              end
              next if cells.empty?
              io << "      profile " << profile_id << ": " << cells.join(" ") << '\n'
            end
          end
        else
          cells = accepting_columns.compact_map do |column|
            entry = accepts.fallback_entry(column.lexer_state, column.scanner_state)
            next unless entry
            "#{column.lexer_state}:ss#{column.scanner_state}=>#{entry_label(entry)}"
          end
          io << "    Fallback: " << cells.join(" ") << '\n' unless cells.empty?
        end
        io << '\n'
      end

      private def entry_label(entry : Lrama::ScannerAccepts::Entry) : String
        entry.token || (entry.layout? ? "layout" : "skip")
      end

      private def report_useless_lex_prec(io : IO, states : Lrama::States) : Nil
        return unless states.scanner_accepts
        spec = states.lexer_spec
        return unless spec
        used = states.pslr_used_lex_prec_indices
        useless = [] of Lrama::LexerSpec::LexicalPrecedence
        spec.lexical_precedences.each_with_index do |entry, index|
          useless << entry unless used.includes?(index)
        end
        return if useless.empty?
        io << "PSLR Useless %lex-prec Rules\n\n"
        useless.each do |entry|
          io << "    " << entry.left << ' ' << entry.operator << ' ' << entry.right
          io << " (line " << entry.line << ")\n"
        end
        io << '\n'
      end

      private def report_context_useless_lex_prec(io : IO, states : Lrama::States, accepts : Lrama::ScannerAccepts) : Nil
        spec = states.lexer_spec
        return unless spec
        unused = spec.lexical_precedences.each_with_index.reject { |_, index| accepts.used_precedence_indices.includes?(index) }.to_a
        return if unused.empty?
        io << "PSLR Context-Useless %lex-prec Rules\n\n"
        io << "    No decision in a structurally reachable token-reading state uses:\n"
        unused.each do |entry, _|
          io << "    " << entry.left << ' ' << entry.operator << ' ' << entry.right << " [line " << entry.line << "]\n"
        end
        io << '\n'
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
        io << "    fallback profiles: " << accepts.fallback_profile_count("INITIAL") << '\n'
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
