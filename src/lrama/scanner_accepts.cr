require "./pslr_lexical_ties"
require "./pslr_scanner_compatibility"

module Lrama
  # Per-parser-state accepting-token profiles used to build scanner accepts rows.
  class PslrTokenProfiles
    getter profiles : Array(Array(Int32))

    def initialize(@grammar : Grammar, @states : States)
      @profiles = compute
    end

    private def compute : Array(Array(Int32))
      profiles = Array.new(@states.states.size) { [] of Int32 }
      layout_numbers = layout_token_numbers
      groups = tie_groups
      @states.states.each do |state|
        next if state.id < 0 || state.id >= profiles.size
        symbols = [] of Int32
        state.selected_term_transitions.each do |shift|
          if number = shift.next_sym.number
            symbols << number
          end
        end
        state.reduces.each do |reduce|
          state.acceptable_reduce_lookahead(reduce).each do |token|
            if number = token.number
              symbols << number
            end
          end
        end
        state.resolved_conflicts.each do |conflict|
          next unless conflict.which == :error
          if number = conflict.symbol.number
            symbols.reject! { |value| value == number }
          end
        end
        symbols = expand_ties(symbols, groups)
        symbols.concat(layout_numbers)
        symbols.uniq!
        symbols.sort!
        profiles[state.id] = symbols
      end
      profiles
    end

    private def layout_token_numbers : Array(Int32)
      @grammar.terms.compact_map do |term|
        name = term.name
        display_name = term.display_name
        next unless name.starts_with?("YYLAYOUT") || display_name.starts_with?("YYLAYOUT")
        term.number
      end
    end

    private def tie_groups : Array(Array(Int32))
      spec = @grammar.lexer_spec
      return [] of Array(Int32) unless spec
      return [] of Array(Int32) if spec.lexical_ties.empty?
      numbers_by_name = {} of String => Int32
      @grammar.terms.each do |term|
        next unless number = term.number
        numbers_by_name[term.name] = number
        numbers_by_name[term.display_name] = number
        if alias_name = term.alias_name
          numbers_by_name[alias_name] = number
        end
      end
      PslrLexicalTies.new(spec).groups.map do |names|
        names.compact_map { |name| numbers_by_name[name]? }
      end
    end

    private def expand_ties(symbols : Array(Int32), groups : Array(Array(Int32))) : Array(Int32)
      return symbols if groups.empty?
      expanded = symbols.dup
      groups.each do |group|
        expanded.concat(group) if group.any? { |number| symbols.includes?(number) }
      end
      expanded
    end
  end

  # Structured pseudo-scanner rows derived from the lexer FSA and parser profiles.
  class ScannerAccepts
    record Entry, rule_index : Int32, token : String?, kind : Symbol do
      def token? : Bool
        kind == :token
      end

      def layout? : Bool
        kind == :layout
      end

      def skip? : Bool
        kind == :skip
      end
    end

    record Column, lexer_state : String, scanner_state : Int32

    record Conflict,
      state_id : Int32,
      lexer_state : String,
      scanner_state : Int32,
      shorter : Array(String),
      shorter_token : String?,
      longer : Array(String)

    getter rows : Array(Hash(Column, Entry))
    getter fallback : Hash(Column, Entry)
    getter fallback_profiles : Hash(String, Array(Hash(Int32, Tuple(Int32, Int32))))
    getter columns : Array(Column)
    getter conflicts : Array(Conflict)
    getter profiles : Array(Array(String))
    getter lexer_states : Array(String)
    getter used_precedence_indices : Set(Int32) = Set(Int32).new

    @scanner_state_counts : Hash(String, Int32)
    @scanner_transitions : Hash(String, Array(Array(Int32)))

    def initialize(
      @rows : Array(Hash(Column, Entry)),
      @fallback : Hash(Column, Entry),
      @fallback_profiles : Hash(String, Array(Hash(Int32, Tuple(Int32, Int32)))),
      @columns : Array(Column),
      @conflicts : Array(Conflict),
      @profiles : Array(Array(String)),
      @lexer_states : Array(String),
      @scanner_state_counts : Hash(String, Int32),
      @scanner_transitions : Hash(String, Array(Array(Int32))),
      @rule_tokens : Array(String?),
      @rule_kinds : Array(Symbol),
    )
    end

    def self.build(grammar : Grammar, states : States, profiles : Array(Array(Int32))? = nil) : ScannerAccepts
      numeric_profiles = profiles || PslrTokenProfiles.new(grammar, states).profiles
      Builder.new(grammar, states, numeric_profiles).build
    end

    def row(state_id : Int32) : Hash(Column, Entry)
      @rows[state_id]? || raise "Unknown parser state: #{state_id}"
    end

    def entry(state_id : Int32, lexer_state : String, scanner_state : Int32) : Entry?
      row(state_id)[Column.new(lexer_state, scanner_state)]?
    end

    def token(state_id : Int32, lexer_state : String, scanner_state : Int32) : String?
      entry(state_id, lexer_state, scanner_state).try(&.token)
    end

    def fallback_entry(lexer_state : String, scanner_state : Int32) : Entry?
      @fallback[Column.new(lexer_state, scanner_state)]?
    end

    def fallback_token(lexer_state : String, scanner_state : Int32) : String?
      fallback_entry(lexer_state, scanner_state).try(&.token)
    end

    def scanner_state_count(lexer_state : String) : Int32
      @scanner_state_counts[lexer_state]? || 0
    end

    def fallback_profile_count(lexer_state : String) : Int32
      @fallback_profiles[lexer_state]?.try(&.size) || 0
    end

    def fallback_profile_accepts(lexer_state : String) : Array(Array(Int32))
      width = scanner_state_count(lexer_state)
      profiles = @fallback_profiles[lexer_state]? || [] of Hash(Int32, Tuple(Int32, Int32))
      Array.new(profiles.size) do |profile_id|
        row = Array(Int32).new(width, -1)
        if profile = profiles[profile_id]?
          profile.each do |state_id, transition|
            row[state_id] = transition[1] if state_id >= 0 && state_id < width
          end
        end
        row
      end
    end

    def fallback_profile_nexts(lexer_state : String) : Array(Array(Int32))
      width = scanner_state_count(lexer_state)
      profiles = @fallback_profiles[lexer_state]? || [] of Hash(Int32, Tuple(Int32, Int32))
      Array.new(profiles.size) do |profile_id|
        row = Array(Int32).new(width, profile_id)
        if profile = profiles[profile_id]?
          profile.each do |state_id, transition|
            row[state_id] = transition[0] if state_id >= 0 && state_id < width
          end
        end
        row
      end
    end

    def entry_for_rule(rule_index : Int32) : Entry
      kind = @rule_kinds[rule_index]? || :skip
      token = @rule_tokens[rule_index]?
      Entry.new(rule_index, token, kind)
    end

    def fallback_profile_transition(lexer_state : String, profile_id : Int32, scanner_state : Int32) : Tuple(Int32, Entry?)?
      profiles = @fallback_profiles[lexer_state]?
      return unless profiles
      profile = profiles[profile_id]?
      return unless profile
      transition = profile[scanner_state]?
      return unless transition
      next_profile, rule_index = transition
      entry = rule_index >= 0 ? entry_for_rule(rule_index) : nil
      {next_profile, entry}
    end

    def path_dependent_fallback? : Bool
      @lexer_states.any? do |lexer_state|
        profiles = @fallback_profiles[lexer_state]?
        next false unless profiles
        profiles.any? do |profile|
          profile.any? do |state_id, transition|
            rule_index = transition[1]
            next false if rule_index < 0
            flat_rule = @fallback[Column.new(lexer_state, state_id)]?.try(&.rule_index)
            flat_rule != rule_index
          end
        end
      end
    end

    def dfa_state_for(lexer_state : String, lexeme : String) : Int32?
      transitions = @scanner_transitions[lexer_state]?
      return unless transitions
      state = 0
      lexeme.to_slice.each do |byte|
        return if state < 0 || state >= transitions.size
        state = transitions[state][byte]
        return if state < 0
      end
      state
    end

    def rule_row(state_id : Int32, lexer_state : String) : Array(Int32)
      row = Array.new(@scanner_state_counts[lexer_state]? || 0, -1)
      self.row(state_id).each do |column, entry|
        next unless column.lexer_state == lexer_state
        next if column.scanner_state < 0 || column.scanner_state >= row.size
        row[column.scanner_state] = entry.rule_index
      end
      row
    end

    def rule_fallback(lexer_state : String) : Array(Int32)
      row = Array.new(@scanner_state_counts[lexer_state]? || 0, -1)
      @fallback.each do |column, entry|
        next unless column.lexer_state == lexer_state
        next if column.scanner_state < 0 || column.scanner_state >= row.size
        row[column.scanner_state] = entry.rule_index
      end
      row
    end

    def parser_state_count : Int32
      @rows.size
    end

    def scanner_fsa_state_count : Int32
      @scanner_state_counts.values.sum
    end

    def column_count : Int32
      @columns.size
    end

    def defined_count : Int32
      @rows.sum(&.size)
    end

    def undefined_count : Int32
      parser_state_count * column_count - defined_count
    end

    def token_count : Int32
      count_entries(:token)
    end

    def layout_count : Int32
      count_entries(:layout)
    end

    def skip_count : Int32
      count_entries(:skip)
    end

    def fallback_count : Int32
      @fallback.size
    end

    def distinct_profile_count : Int32
      @profiles.uniq.size
    end

    private def count_entries(kind : Symbol) : Int32
      @rows.sum { |row| row.values.count { |entry| entry.kind == kind } }
    end

    private class Builder
      getter grammar : Grammar
      getter states : States
      getter numeric_profiles : Array(Array(Int32))

      @spec : LexerSpec?
      @lexer_tables : LexerBuilder::TablesByState?
      @rule_tokens : Array(String?)
      @rule_kinds : Array(Symbol)
      @precedences : Array(LexerSpec::LexicalPrecedence)

      def initialize(@grammar : Grammar, @states : States, @numeric_profiles : Array(Array(Int32)))
        @spec = @grammar.lexer_spec
        @lexer_tables = @spec.try { |spec| LexerBuilder.new(spec).build }
        @lexer_states = @spec.try(&.states) || ["INITIAL"]
        @names_by_number = {} of Int32 => String
        @grammar.terms.each do |term|
          next unless number = term.number
          @names_by_number[number] = term.name
        end
        rules = @spec.try(&.rules) || [] of LexerSpec::Rule
        @rule_tokens = [] of String?
        @rule_kinds = [] of Symbol
        rules.each do |rule|
          kind = if rule.layout?
                   :layout
                 elsif rule.skip?
                   :skip
                 else
                   :token
                 end
          @rule_kinds << kind
          @rule_tokens << rule.name
        end
        @precedences = @spec.try(&.lexical_precedences) || [] of LexerSpec::LexicalPrecedence
      end

      def build : ScannerAccepts
        rows = Array.new(@states.states.size) { {} of Column => Entry }
        fallback = {} of Column => Entry
        fallback_profiles = {} of String => Array(Hash(Int32, Tuple(Int32, Int32)))
        columns = [] of Column
        conflicts = [] of Conflict
        profiles = profile_names
        state_counts = {} of String => Int32
        transitions = {} of String => Array(Array(Int32))
        all_tokens = @rule_tokens.compact.to_set
        reachable = @states.reachable_state_ids
        used_precedences = Set(Int32).new

        if tables_by_state = @lexer_tables
          tables_by_state.tables.each_with_index do |table, index|
            lexer_state = @lexer_states[index]? || "INITIAL"
            state_counts[lexer_state] = table.transitions.size
            transitions[lexer_state] = table.transitions
            collect_columns(lexer_state, table, columns)

            fallback_resolver = make_resolver(lexer_state, table, all_tokens, true, nil)
            fallback.merge!(fallback_resolver.compute_row)
            fallback_profiles[lexer_state] = fallback_resolver.fallback_profiles

            @states.states.each do |state|
              accepted = profiles[state.id]?.try(&.to_set) || Set(String).new
              resolver = make_resolver(lexer_state, table, accepted, false, state.id)
              rows[state.id].merge!(resolver.compute_row)
              if reachable.includes?(state.id) && (state.reduces.size != 1 || !state.term_transitions.empty?)
                conflicts.concat(resolver.conflicts)
                used_precedences.concat(resolver.used_precedence_indices)
              end
            end
          end
        end

        result = ScannerAccepts.new(rows, fallback, fallback_profiles, columns, conflicts, profiles, @lexer_states, state_counts, transitions, @rule_tokens, @rule_kinds)
        result.used_precedence_indices.concat(used_precedences)
        result
      end

      private def profile_names : Array(Array(String))
        @numeric_profiles.map do |numbers|
          names = numbers.compact_map { |number| @names_by_number[number]? }
          names.uniq!
          names.sort!
          names
        end
      end

      private def collect_columns(lexer_state : String, table : LexerBuilder::Tables, columns : Array(Column))
        table.accept_rules.each_with_index do |rules, scanner_state|
          columns << Column.new(lexer_state, scanner_state) unless rules.empty?
        end
      end

      private def make_resolver(
        lexer_state : String,
        table : LexerBuilder::Tables,
        accepted : Set(String),
        fallback : Bool,
        state_id : Int32?,
      ) : RowResolver
        RowResolver.new(
          lexer_state, table, accepted, fallback, state_id,
          @rule_tokens, @rule_kinds, @precedences
        )
      end

      private class RowResolver
        alias ProfileKey = NamedTuple(shorter: Array(String), shorter_token: String?, longer: Array(String))

        private struct TokenResolution
          getter token : String?
          getter? current_match : Bool

          def initialize(@token : String?, @current_match : Bool)
          end
        end

        getter conflicts : Array(Conflict)
        getter fallback_profiles : Array(Hash(Int32, Tuple(Int32, Int32)))
        getter used_precedence_indices : Set(Int32) = Set(Int32).new

        def initialize(
          @lexer_state : String,
          @table : LexerBuilder::Tables,
          @accepted : Set(String),
          @fallback : Bool,
          @state_id : Int32?,
          @rule_tokens : Array(String?),
          @rule_kinds : Array(Symbol),
          @precedences : Array(LexerSpec::LexicalPrecedence),
        )
          @row = {} of Column => Entry
          @profile_map = {} of ProfileKey => Set(Int32)
          @conflicts = [] of Conflict
          @fallback_profiles = [] of Hash(Int32, Tuple(Int32, Int32))
          @fallback_profile_ids = {} of Tuple(Array(String), String?) => Int32
          @token_order = {} of String => Int32
          @rule_tokens.each_with_index do |token, index|
            next unless token
            @token_order[token] ||= index
          end
          fallback_profile_id(Set(String).new, nil) if @fallback
        end

        def compute_row : Hash(Column, Entry)
          resolve(0, Set(String).new, nil)
          @row
        end

        # ameba:disable Metrics/CyclomaticComplexity
        private def resolve(scanner_state : Int32, shorter : Set(String), shorter_token : String?) : Nil
          seen_targets = Set(Int32).new
          @table.transitions[scanner_state].each do |next_state|
            next if next_state < 0
            next unless seen_targets.add?(next_state)
            longer = accepted_tokens(next_state)
            key = profile_key(shorter, shorter_token, longer)
            entry = @profile_map[key]?
            next if entry && entry.includes?(next_state)
            fresh = entry.nil? || entry.empty?
            entry ||= Set(Int32).new
            @profile_map[key] = entry
            resolution = resolve_token(shorter_token, shorter, longer)
            next_token = resolution.token
            mark_used_precedences(next_token, resolution.current_match?, shorter, longer) unless @fallback
            store_entry(next_state, next_token, longer)
            record_conflict(next_state, shorter, shorter_token, longer) if next_token.nil? && !longer.empty? && fresh
            entry.add(next_state)
            next_shorter = shorter.dup
            longer.each { |token| next_shorter.add(token) }
            if @fallback && !longer.empty?
              profile_id = fallback_profile_id(shorter, shorter_token)
              next_profile_id = fallback_profile_id(next_shorter, next_token)
              rule_index = if resolution.current_match? && next_token
                             rule_index_for(next_state, next_token) || -1
                           else
                             -1
                           end
              profile = @fallback_profiles[profile_id]
              profile[next_state] ||= {next_profile_id, rule_index}
            end
            resolve(next_state, next_shorter, next_token)
          end
        end

        private def accepted_tokens(scanner_state : Int32) : Array(String)
          rules = @table.accept_rules[scanner_state]?
          return [] of String unless rules
          names = [] of String
          rules.each do |rule_index|
            token = @rule_tokens[rule_index]?
            next unless token
            next unless @accepted.includes?(token)
            names << token
          end
          names.uniq!
          names.sort!
          names
        end

        private def mark_used_precedences(selected : String?, current : Bool, shorter : Set(String), longer : Array(String)) : Nil
          return unless selected
          @precedences.each_with_index do |entry, index|
            identity = current && entry.identity? && entry.right == selected && entry.left != selected && longer.includes?(entry.left)
            others = current ? shorter.to_a : longer
            used = identity || others.any? { |other| length_precedence_used?(entry, selected, other, current) }
            @used_precedence_indices.add(index) if used
          end
        end

        private def length_precedence_used?(entry : LexerSpec::LexicalPrecedence, selected : String, other : String, longer : Bool) : Bool
          pair = (entry.left == other && entry.right == selected) || (entry.right == other && entry.left == selected)
          return false unless pair
          case entry.length_mode
          when :longest  then longer
          when :shortest then !longer
          when :right    then entry.right == selected
          else                false
          end
        end

        private def fallback_profile_id(shorter : Set(String), selected : String?) : Int32
          key = {shorter.to_a.sort, selected}
          if existing = @fallback_profile_ids[key]?
            return existing
          end
          id = @fallback_profiles.size
          @fallback_profiles << {} of Int32 => Tuple(Int32, Int32)
          @fallback_profile_ids[key] = id
          id
        end

        private def profile_key(shorter : Set(String), shorter_token : String?, longer : Array(String)) : ProfileKey
          {shorter: shorter.to_a.sort, shorter_token: shorter_token, longer: longer}
        end

        private def resolve_token(shorter_token : String?, shorter : Set(String), longer : Array(String)) : TokenResolution
          unless @fallback
            token, updated = PslrMatchResolver.new(@precedences).resolve(shorter.to_a, shorter_token, longer)
            return TokenResolution.new(token, updated)
          end
          return TokenResolution.new(shorter_token, false) if longer.empty?
          if shorter_token
            if longer.all? { |token| longer_loses_to_shorter?(token, shorter_token) }
              return TokenResolution.new(shorter_token, false)
            end
          end
          candidates = longer.select do |candidate|
            beats_longer = longer.all? { |other| identity_candidate_beats?(candidate, other) }
            beats_shorter = shorter.all? { |token| shorter_loses_to_longer?(token, candidate) }
            beats_longer && beats_shorter
          end
          return TokenResolution.new(candidates.first, true) if candidates.size == 1
          return TokenResolution.new(fallback_candidate(longer), true) if @fallback
          TokenResolution.new(nil, false)
        end

        private def fallback_candidate(longer : Array(String)) : String?
          longer.min_by { |token| token_order_key(token) }
        end

        private def identity_candidate_beats?(candidate : String, other : String) : Bool
          return true if candidate == other
          return false if identity_beats?(other, candidate)
          return true if identity_beats?(candidate, other)
          @fallback && token_order_precedes?(candidate, other)
        end

        private def token_order_precedes?(candidate : String, other : String) : Bool
          (token_order_key(candidate) <=> token_order_key(other)) == -1
        end

        private def token_order_key(token : String) : Tuple(Int32, String)
          {@token_order[token]? || @token_order.size, token}
        end

        private def identity_beats?(winner : String, loser : String) : Bool
          @precedences.any? do |entry|
            entry.identity? && entry.left == loser && entry.right == winner
          end
        end

        private def matching_length_entries(left : String, right : String)
          @precedences.select do |entry|
            next false unless entry.length_mode
            (entry.left == left && entry.right == right) ||
              (entry.left == right && entry.right == left)
          end
        end

        private def longer_loses_to_shorter?(longer : String, shorter : String) : Bool
          matching_length_entries(longer, shorter).any? do |entry|
            case entry.length_mode
            when :shortest then true
            when :longest  then false
            when :right    then entry.right == shorter
            else                false
            end
          end
        end

        private def shorter_loses_to_longer?(shorter : String, longer : String) : Bool
          entries = matching_length_entries(shorter, longer)
          if shorter == longer
            return false if entries.any? { |entry| entry.length_mode == :shortest }
            return true
          end
          return @fallback if entries.empty?
          entries.any? do |entry|
            case entry.length_mode
            when :longest  then true
            when :shortest then false
            when :right    then entry.right == longer
            else                false
            end
          end
        end

        private def store_entry(scanner_state : Int32, next_token : String?, longer : Array(String)) : Nil
          token_entry : Entry? = nil
          if token = next_token
            if longer.includes?(token)
              if rule_index = rule_index_for(scanner_state, token)
                kind = @rule_kinds[rule_index]? || :token
                token_entry = Entry.new(rule_index, token, kind)
              end
            end
          end
          skipped = skipped_rule(scanner_state)
          entry = combine_entries(token_entry, skipped)
          return unless entry
          @row[Column.new(@lexer_state, scanner_state)] ||= entry
        end

        private def combine_entries(token_entry : Entry?, skipped_rule : Int32?) : Entry?
          return token_entry unless skipped_rule
          skipped = skipped_entry(skipped_rule)
          return skipped unless token_entry
          skipped_rule < token_entry.rule_index ? skipped : token_entry
        end

        private def skipped_entry(rule_index : Int32) : Entry
          kind = @rule_kinds[rule_index]? || :skip
          Entry.new(rule_index, nil, kind == :layout ? :layout : :skip)
        end

        private def skipped_rule(scanner_state : Int32) : Int32?
          rules = @table.accept_rules[scanner_state]?
          return unless rules
          rules.find do |rule_index|
            kind = @rule_kinds[rule_index]?
            kind == :layout || kind == :skip
          end
        end

        private def rule_index_for(scanner_state : Int32, token : String) : Int32?
          rules = @table.accept_rules[scanner_state]?
          return unless rules
          rules.find { |rule_index| @rule_tokens[rule_index]? == token }
        end

        private def record_conflict(
          scanner_state : Int32,
          shorter : Set(String),
          shorter_token : String?,
          longer : Array(String),
        ) : Nil
          return if @fallback
          state_id = @state_id
          return unless state_id
          @conflicts << Conflict.new(
            state_id, @lexer_state, scanner_state, shorter.to_a.sort, shorter_token, longer
          )
        end
      end
    end
  end
end
