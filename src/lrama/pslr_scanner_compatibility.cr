require "./pslr_match_resolver"

module Lrama
  # Exhaustive finite product over scanner state, sets of prior matching tokens,
  # selected tokens and equality of selected end positions. Every input prefix
  # is represented, including loops; no input-length bound or pair witness is
  # used as a substitute for scanner equivalence.
  class PslrScannerCompatibility
    alias Key = Tuple(Int32, Array(String), String?, Array(String), String?, Bool)

    @tables : Array(LexerBuilder::Tables)
    @ties : PslrLexicalTies
    @resolver : PslrMatchResolver
    @names : Array(String?)
    @cache = {} of Tuple(Array(String), Array(String)) => Bool

    def initialize(@spec : LexerSpec)
      @tables = LexerBuilder.new(@spec).build.tables
      @ties = PslrLexicalTies.new(@spec)
      @resolver = PslrMatchResolver.new(@spec.lexical_precedences)
      @names = @spec.rules.map(&.name)
    end

    def compatible?(left : Array(String), right : Array(String)) : Bool
      layouts = @spec.token_patterns.select(&.layout?).compact_map(&.name)
      a = (@ties.expand(left) | layouts).sort
      b = (@ties.expand(right) | layouts).sort
      return true if a == b
      key = {a, b}
      @cache.fetch(key) { @cache[key] = @tables.all? { |table| compare(table, a, b) } }
    end

    private def compare(table : LexerBuilder::Tables, left : Array(String), right : Array(String)) : Bool
      initial : Key = {0, [] of String, nil, [] of String, nil, true}
      pending = [initial] of Key
      seen = Set(Key).new
      seen.add(initial)
      index = 0
      while index < pending.size
        current = pending[index]
        index += 1
        table.transitions[current[0]].uniq.each do |target|
          next if target < 0
          child = advance(table, target, current, left, right)
          return false unless selections_compatible?(child)
          pending << child if seen.add?(child)
        end
      end
      true
    end

    private def advance(table : LexerBuilder::Tables, target : Int32, previous : Key, left : Array(String), right : Array(String)) : Key
      _, previous_a, best_a, previous_b, best_b, equal_end = previous
      names = table.accept_rules[target].compact_map { |rule| @names[rule] }.uniq!
      current_a = names & left
      current_b = names & right
      selected_a, updated_a = @resolver.resolve(previous_a, best_a, current_a)
      selected_b, updated_b = @resolver.resolve(previous_b, best_b, current_b)
      matched_a = (previous_a | current_a).sort!
      matched_b = (previous_b | current_b).sort!
      same_end = updated_a && updated_b ? true : (updated_a || updated_b ? false : equal_end)
      {target, matched_a, selected_a, matched_b, selected_b, same_end}
    end

    private def selections_compatible?(key : Key) : Bool
      _, matched_a, selected_a, matched_b, selected_b, same_end = key
      return true if matched_a.empty? || matched_b.empty?
      return true if selected_a.nil? && selected_b.nil?
      selected_a == selected_b && same_end
    end
  end
end
