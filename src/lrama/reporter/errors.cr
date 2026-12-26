require "./errors/probe"

module Lrama
  class Reporter
    class Errors
      struct Entry
        getter state_id : Int32
        # Runtime diagnostic expectations, unioned over this entry's witnesses.
        getter expected : Array(String)
        getter unexpected : Array(String)
        getter inputs : Array(Array(String))
        getter? shortest : Bool

        def initialize(
          @state_id : Int32,
          @expected : Array(String),
          @unexpected : Array(String),
          @inputs : Array(Array(String)),
          @shortest : Bool = false,
        )
        end
      end

      # Completeness concerns *first exposed errors*, not LR graph reachability.
      # When incomplete, absent states are unknown and minimality is unproved.
      record Analysis,
        entries : Array(Entry),
        complete : Bool,
        reasons : Array(String),
        unreported_states : Array(Int32),
        configurations : Int32,
        lac : Bool

      def initialize(errors : Bool = false, *, @max_configurations : Int32 = 4096, @max_tokens : Int32 = 32, @max_steps : Int32 = 10000, **_options)
        raise ArgumentError.new("invalid error witness search limits") if @max_configurations < 1 || @max_tokens < 0 || @max_steps < 1
        @enabled = errors
      end

      def report(io : IO, states : Lrama::States) : Nil
        return unless @enabled
        analysis = analyze(states)
        io << "Reachable Error States\n\n"
        io << "    model: resolved syntactic tables; first error; recovery/actions/scanner effects disabled\n"
        io << "    LAC: " << (analysis.lac ? "enabled" : "disabled") << "; on_error_reduce: runtime fallbacks\n"
        io << "    cost: lexer reads (EOF costs one); ties: terminal-number order\n"
        io << "    limits: " << @max_configurations << " configurations, " << @max_tokens << " reads, " << @max_steps << " reduction/LAC steps per replay\n"
        if analysis.complete
          io << "    search: complete; inputs shortest per (state, unexpected token)\n"
          io << "    no first error in states: " << analysis.unreported_states.join(", ") << '\n'
        else
          io << "    search: incomplete (" << analysis.reasons.join(", ") << "); minimality unknown\n"
          io << "    unknown first-error states: " << analysis.unreported_states.join(", ") << '\n'
        end
        io << "    expected: runtime diagnostic union over emitted witnesses\n\n"
        if analysis.entries.empty?
          io << (analysis.complete ? "    (none)\n\n" : "    (no witnesses found; unknown)\n\n")
        end
        analysis.entries.each do |entry|
          io << "State " << entry.state_id << '\n'
          io << "    expected: " << (entry.expected.empty? ? "(none)" : entry.expected.join(", ")) << '\n'
          io << "    unexpected: " << entry.unexpected.join(", ") << '\n'
          entry.inputs.each do |input|
            io << "    input: " << (input.empty? ? "(empty)" : input.join(" ")) << '\n'
          end
          io << '\n'
        end
      end

      # Use analyze when completeness/unknown results matter to the caller.
      def entries(states : Lrama::States) : Array(Entry)
        analyze(states).entries
      end

      # Breadth-first search of full stacks at lexer request boundaries. Equal
      # stacks have identical futures in this static model, so the earliest
      # prefix dominates. No nonterminal-edge approximation is used.
      # ameba:disable Metrics/CyclomaticComplexity
      def analyze(states : Lrama::States) : Analysis
        terms = states.terms.reject { |sym| sym.error_symbol? || sym.undef_symbol? || sym.accept_symbol? }.sort_by! { |sym| sym.number || 0 }
        names = {} of Int32 => String
        states.terms.each { |term| names[term.number || 0] = token_name(term) }
        grammar = states.grammar
        value = grammar.define["parse.lac"]?
        lac = grammar.pslr_defined? || {"full", "1", "true", "yes", "on"}.includes?(value.to_s.strip.downcase)
        table = Lrama::TableBuilder.new(states, grammar)
        probe = Probe.new(table, names, lac, @max_steps)
        queue = [[] of Int32]
        seen = Set(Array(Int32)).new
        witnesses = {} of Tuple(Int32, Int32) => Tuple(Array(Int32), Array(String))
        reasons = Set(String).new
        index = 0
        # Replay empty input too: default-only errors need no lexer read.
        initial = probe.execute([] of Int32)
        if initial.kind == :need_token
          seen.add(initial.stack)
        else
          record_attempt(initial, [] of Int32, witnesses, reasons)
          queue.clear
        end
        while index < queue.size
          prefix = queue[index]
          index += 1
          if prefix.size >= @max_tokens
            reasons.add("token limit")
            next
          end
          terms.each do |term|
            input = prefix + [term.number || 0]
            attempt = probe.execute(input)
            unless attempt.kind == :need_token
              record_attempt(attempt, input, witnesses, reasons)
              next
            end
            if term.eof_symbol?
              reasons.add("read after EOF")
            elsif !seen.includes?(attempt.stack)
              if seen.size >= @max_configurations
                reasons.add("configuration limit")
              else
                seen.add(attempt.stack)
                queue << input
              end
            end
          end
        end
        complete = reasons.empty?
        result = witnesses.group_by { |key, _| key[0] }.map do |state_id, pairs|
          expected = pairs.flat_map { |_, data| data[1] }.uniq!
          unexpected = pairs.map { |key, _| names[key[1]]? || "(no lookahead)" }
          inputs = pairs.map { |_, data| data[0].map { |number| names[number] } }
          Entry.new(state_id, expected, unexpected, inputs, complete)
        end.sort_by!(&.state_id)
        reported = result.map(&.state_id)
        absent = states.states.map(&.id).reject { |id| reported.includes?(id) }
        Analysis.new(result, complete, reasons.to_a.sort!, absent, seen.size, lac)
      end

      private def record_attempt(attempt : Attempt, input : Array(Int32), witnesses, reasons) : Nil
        case attempt.kind
        when :error
          state = attempt.stack.last
          key = {state, attempt.unexpected}
          witnesses[key] ||= {input.first(attempt.reads), attempt.expected}
        when :step_limit
          reasons.add("reduction/LAC step limit")
        end
      end

      private def token_name(symbol : Lrama::Grammar::Symbol) : String
        name = symbol.display_name
        if name.starts_with?('"') && name.ends_with?('"') && name.size >= 2
          name[1...-1]
        else
          name
        end
      end
    end
  end
end
