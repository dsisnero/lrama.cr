module Lrama
  class Reporter
    class Errors
      struct Entry
        getter state_id : Int32
        getter expected : Array(String)
        getter unexpected : Array(String)
        getter inputs : Array(Array(String))

        def initialize(
          @state_id : Int32,
          @expected : Array(String),
          @unexpected : Array(String),
          @inputs : Array(Array(String)),
        )
        end
      end

      def initialize(errors : Bool = false, **_options)
        @enabled = errors
      end

      def report(io : IO, states : Lrama::States) : Nil
        return unless @enabled
        entries = build_entries(states)
        io << "Reachable Error States\n\n"
        if entries.empty?
          io << "    (none)\n\n"
          return
        end
        entries.each do |entry|
          io << "State " << entry.state_id << '\n'
          io << "    expected: " << (entry.expected.empty? ? "(none)" : entry.expected.join(", ")) << '\n'
          io << "    unexpected: " << entry.unexpected.join(", ") << '\n'
          entry.inputs.each do |input|
            io << "    input: " << (input.empty? ? "(empty)" : input.join(" ")) << '\n'
          end
          io << '\n'
        end
      end

      def entries(states : Lrama::States) : Array(Entry)
        build_entries(states)
      end

      private def build_entries(states : Lrama::States) : Array(Entry)
        terms = states.terms.reject do |sym|
          sym.error_symbol? || sym.undef_symbol? || sym.accept_symbol?
        end
        terminals = shortest_terminals(states)
        paths = shortest_paths(states, terminals)
        result = [] of Entry

        states.states.each do |state|
          path = paths[state.id]?
          next unless path
          explicit = Set(Lrama::Grammar::Symbol).new
          state.selected_term_transitions.each { |shift| explicit.add(shift.next_sym) }
          state.reduces.each do |reduce|
            reduce.selected_look_ahead.each { |sym| explicit.add(sym) }
          end
          error_cells = Set(Lrama::Grammar::Symbol).new
          state.resolved_conflicts.each do |conflict|
            error_cells.add(conflict.symbol) if conflict.which == :error
          end
          has_fallback = !state.default_reduction_rule.nil? || !state.on_error_reduce_rule.nil?
          expected = [] of String
          unexpected = [] of String
          inputs = [] of Array(String)

          terms.each do |term|
            name = token_name(term)
            if error_cells.includes?(term)
              unexpected << name
              inputs << (path + [name])
            elsif !explicit.includes?(term)
              unless has_fallback
                unexpected << name
                inputs << (path + [name])
              end
            else
              expected << name
            end
          end

          next if unexpected.empty?
          result << Entry.new(state.id, expected, unexpected, inputs)
        end

        result
      end

      private def token_name(symbol : Lrama::Grammar::Symbol) : String
        name = symbol.display_name
        if name.starts_with?('"') && name.ends_with?('"') && name.size >= 2
          name[1...-1]
        else
          name
        end
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def shortest_terminals(states : Lrama::States) : Hash(Lrama::Grammar::Symbol, Array(String))
        rules_by_lhs = Hash(Lrama::Grammar::Symbol, Array(Lrama::Grammar::Rule)).new
        states.rules.each do |rule|
          lhs = rule.lhs
          next unless lhs
          next if lhs.accept_symbol?
          rules_by_lhs[lhs] ||= [] of Lrama::Grammar::Rule
          rules_by_lhs[lhs] << rule
        end

        best = {} of Lrama::Grammar::Symbol => Array(String)
        loop do
          changed = false
          rules_by_lhs.each do |lhs, rules|
            rules.each do |rule|
              candidate = [] of String
              feasible = true
              (rule.rhs || [] of Lrama::Grammar::Symbol).each do |sym|
                if sym.term?
                  if sym.error_symbol? || sym.undef_symbol? || sym.accept_symbol?
                    feasible = false
                    break
                  end
                  candidate << token_name(sym)
                else
                  if sequence = best[sym]?
                    candidate.concat(sequence)
                  else
                    feasible = false
                    break
                  end
                end
              end
              next unless feasible
              current = best[lhs]?
              next if current && current.size <= candidate.size
              best[lhs] = candidate
              changed = true
            end
          end
          break unless changed
        end
        best
      end

      private def shortest_paths(states : Lrama::States, terminals : Hash(Lrama::Grammar::Symbol, Array(String))) : Array(Array(String)?)
        count = states.states.size
        distance = Array(Int32).new(count, Int32::MAX)
        paths = Array(Array(String)?).new(count, nil)
        visited = Array(Bool).new(count, false)
        distance[0] = 0
        paths[0] = [] of String

        loop do
          u = -1
          best_distance = Int32::MAX
          count.times do |index|
            next if visited[index]
            if distance[index] < best_distance
              best_distance = distance[index]
              u = index
            end
          end
          break if u < 0
          visited[u] = true
          state = states.states[u]
          current_path = paths[u] || [] of String

          state.selected_term_transitions.each do |transition|
            sym = transition.next_sym
            next if sym.error_symbol? || sym.undef_symbol? || sym.accept_symbol?
            relax_path(u, [token_name(sym)], transition.to_state.id, distance, paths, current_path)
          end
          state.nterm_transitions.each do |transition|
            sym = transition.next_sym
            sequence = terminals[sym]?
            next unless sequence
            relax_path(u, sequence, transition.to_state.id, distance, paths, current_path)
          end
        end

        paths
      end

      private def relax_path(
        from_id : Int32,
        sequence : Array(String),
        to_id : Int32,
        distance : Array(Int32),
        paths : Array(Array(String)?),
        current_path : Array(String),
      ) : Nil
        return if to_id < 0 || to_id >= distance.size
        candidate_distance = distance[from_id] + sequence.size
        return unless candidate_distance < distance[to_id]
        distance[to_id] = candidate_distance
        paths[to_id] = current_path + sequence
      end
    end
  end
end
