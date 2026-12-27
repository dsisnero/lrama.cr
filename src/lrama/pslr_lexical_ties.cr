module Lrama
  # Finalized token-pair decisions, followed by transitive tie closure. A set
  # declaration contributes only scanner-conflicting cross pairs, not a clique
  # containing all members of either operand.
  class PslrLexicalTies
    alias Pair = Tuple(String, String)
    getter groups : Array(Array(String))
    getter no_ties : Set(Pair)

    def initialize(@spec : LexerSpec)
      names = @spec.token_patterns.compact_map(&.name).uniq!
      conflicts = LexicalConflictAnalyzer.new(@spec).analyze.map { |entry| pair(entry.left, entry.right) }.to_set
      decisions = {} of Pair => Tuple(Int32, Bool)
      ambiguous = Set(Pair).new
      @spec.lexical_ties.each { |decl| add(decisions, ambiguous, conflicts, decl.left, decl.right, true) }
      @spec.lexical_no_ties.each { |decl| add(decisions, ambiguous, conflicts, decl.left, decl.right, false) }
      unless ambiguous.empty?
        raise ParseError.new("lex_tie and lex_no_tie conflict for #{ambiguous.first.join(' ')}")
      end
      @groups = names.map { |name| [name] }
      @no_ties = Set(Pair).new
      # A weaker no-tie is overridden only by an already established path of
      # stronger ties. At equal specificity process no-ties first.
      decisions.to_a.sort_by { |entry| {-entry[1][0], entry[1][1] ? 1 : 0} }.each do |key, decision|
        left, right = key
        if decision[1]
          joined = @groups.select { |group| group.includes?(left) || group.includes?(right) }
          @groups.reject! { |group| joined.includes?(group) }
          @groups << joined.flatten.uniq!
        elsif !tied?(left, right)
          @no_ties.add(key)
        end
      end
      if forbidden = @no_ties.find { |left, right| tied?(left, right) }
        raise ParseError.new("lex_no_tie #{forbidden.join(' ')} conflicts with transitive lex_tie closure")
      end
    end

    def tied?(left : String, right : String) : Bool
      left == right || @groups.any? { |group| group.includes?(left) && group.includes?(right) }
    end

    def no_tie?(left : String, right : String) : Bool
      @no_ties.includes?(pair(left, right))
    end

    def expand(names : Array(String)) : Array(String)
      expanded = names.dup
      @groups.each { |group| expanded.concat(group) if group.any? { |name| names.includes?(name) } }
      expanded.uniq
    end

    private def pair(left : String, right : String) : Pair
      left <= right ? {left, right} : {right, left}
    end

    private def operand(name : String) : Array(String)
      return @spec.token_patterns.compact_map(&.name).uniq! if name == "yyall"
      if members = @spec.symbol_sets[name]?
        members.flat_map { |member| operand(member) }.uniq!
      else
        [name]
      end
    end

    private def token?(name : String) : Bool
      name != "yyall" && !@spec.symbol_sets.has_key?(name)
    end

    private def specificity(left : String, right : String) : Int32
      if token?(left) && token?(right)
        3
      elsif left == "yyall" && right == "yyall"
        0
      elsif token?(left) || token?(right)
        2
      else
        1
      end
    end

    private def add(decisions, ambiguous, conflicts, left : String, right : String, tie : Bool) : Nil
      rank = specificity(left, right)
      operand(left).each do |a|
        operand(right).each do |b|
          next if a == b
          key = pair(a, b)
          next if rank < 3 && !conflicts.includes?(key)
          existing = decisions[key]?
          if existing.nil? || existing[0] < rank
            decisions[key] = {rank, tie}
            ambiguous.delete(key)
          elsif existing[0] == rank && existing[1] != tie
            ambiguous.add(key)
          end
        end
      end
    end
  end
end
