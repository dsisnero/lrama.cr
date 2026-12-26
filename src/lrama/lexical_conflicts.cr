module Lrama
  class LexicalConflict
    getter kind : Symbol # :identity or :length
    getter left : String
    getter right : String
    getter witness : String
    getter left_length : Int32
    getter right_length : Int32
    getter states : Array(String)
    property resolution : Symbol # :resolved, :tied, :no_tie, or :unresolved
    property winner : String?
    property operator : String?

    def initialize(
      @kind : Symbol,
      @left : String,
      @right : String,
      @witness : String,
      @left_length : Int32,
      @right_length : Int32,
      @states : Array(String),
    )
      @resolution = :unresolved
      @winner = nil
      @operator = nil
    end

    def resolved? : Bool
      resolution == :resolved
    end
  end

  class LexicalConflictBinding
    getter left_name : String
    getter right_name : String
    getter left_number : Int32
    getter right_number : Int32
    getter conflicts : Array(LexicalConflict)

    def initialize(
      @left_name : String,
      @right_name : String,
      @left_number : Int32,
      @right_number : Int32,
      @conflicts : Array(LexicalConflict),
    )
    end
  end

  class PslrLexicalInadequacy
    getter state_id : Int32
    getter conflict : LexicalConflict
    property split_state_ids : Array(Int32)
    property profile_tokens : Array(String)

    def initialize(@state_id : Int32, @conflict : LexicalConflict)
      @split_state_ids = [] of Int32
      @profile_tokens = [] of String
    end

    def left
      conflict.left
    end

    def right
      conflict.right
    end

    def kind
      conflict.kind
    end

    def witness
      conflict.witness
    end

    def resolution
      conflict.resolution
    end

    def resolved_by_split? : Bool
      split_state_ids.size > 1
    end

    def unresolved? : Bool
      !resolved_by_split? && resolution != :resolved
    end

    def resolution_description : String
      if conflict.resolved?
        winner = conflict.winner
        operator = conflict.operator
        if winner && operator
          "resolved to #{winner} by #{operator}"
        elsif winner
          "resolved to #{winner}"
        else
          "resolved"
        end
      else
        resolution.to_s
      end
    end

    def split_states_description : String
      return "(none)" if split_state_ids.empty?
      "[#{split_state_ids.join(", ")}]"
    end

    def profile_description : String
      return "(none)" if profile_tokens.empty?
      "[#{profile_tokens.join(", ")}]"
    end

    def description : String
      "State #{state_id}: #{kind} conflict #{left} / #{right}, witness #{witness.inspect}, " \
      "resolution #{resolution_description}, split states #{split_states_description}, " \
      "profile #{profile_description}"
    end

    def to_s(io : IO) : Nil
      io << "state " << state_id << " " << kind << " conflict " << left << "/" << right
      io << " witness=" << witness.inspect << " resolution=" << resolution
      io << " split_states=" << split_state_ids.join(",")
    end
  end

  class LexicalConflictAnalyzer
    alias ProductKey = NamedTuple(left: Int32, right: Int32, has_left: Bool, has_right: Bool)
    alias PatternEntry = NamedTuple(name: String, states: Array(String), dfa: LexerBuilder::Tables)

    getter used_precedence_indices : Set(Int32)

    def initialize(@spec : LexerSpec)
      @used_precedence_indices = Set(Int32).new
    end

    def analyze : Array(LexicalConflict)
      entries = [] of PatternEntry
      @spec.token_patterns.each do |pattern|
        next unless pattern.token? || pattern.layout?
        name = pattern.name
        next unless name
        entries << {
          name:   name,
          states: pattern.states,
          dfa:    LexerBuilder.pattern_dfa(pattern.pattern),
        }
      end

      conflicts = [] of LexicalConflict
      entries.each_with_index do |left, index|
        ((index + 1)...entries.size).each do |right_index|
          right = entries[right_index]
          next if left[:name] == right[:name]
          states = left[:states] & right[:states]
          next if states.empty?
          identity_witness, length_witness = find_witnesses(left[:dfa], right[:dfa])
          if witness = identity_witness
            length = witness.bytesize
            conflict = LexicalConflict.new(:identity, left[:name], right[:name], witness, length, length, states.dup)
            resolve(conflict)
            conflicts << conflict
          end
          if witness = length_witness
            left_length, right_length = matched_lengths(left[:dfa], right[:dfa], witness)
            conflict = LexicalConflict.new(:length, left[:name], right[:name], witness, left_length, right_length, states.dup)
            resolve(conflict)
            conflicts << conflict
          end
        end
      end
      conflicts
    end

    # ameba:disable Metrics/CyclomaticComplexity
    private def find_witnesses(left : LexerBuilder::Tables, right : LexerBuilder::Tables) : Tuple(String?, String?)
      start : ProductKey = {left: 0, right: 0, has_left: false, has_right: false}
      queue = [start]
      visited = Set(ProductKey).new
      visited.add(start)
      parents = {} of ProductKey => Tuple(ProductKey, UInt8)
      identity_key : ProductKey? = nil
      length_key : ProductKey? = nil
      queue_index = 0

      while queue_index < queue.size
        current = queue[queue_index]
        queue_index += 1

        256.times do |byte_value|
          byte = byte_value.to_u8
          next_left = transition_for(left, current[:left], byte)
          next_right = transition_for(right, current[:right], byte)
          next if next_left == -1 && next_right == -1
          accept_left = accepts?(left, next_left)
          accept_right = accepts?(right, next_right)

          new_has_left = current[:has_left] || accept_left
          new_has_right = current[:has_right] || accept_right
          child : ProductKey = {left: next_left, right: next_right, has_left: new_has_left, has_right: new_has_right}
          unless visited.includes?(child)
            visited.add(child)
            parents[child] = {current, byte}
            queue << child
          end

          if identity_key.nil? && accept_left && accept_right
            identity_key = child
          end

          if length_key.nil? && ((accept_left && !accept_right && current[:has_right]) ||
             (accept_right && !accept_left && current[:has_left]))
            length_key = child
          end

          break if identity_key && length_key
        end

        break if identity_key && length_key
      end

      identity = identity_key.try { |key| witness_for(key, parents) }
      length = length_key.try { |key| witness_for(key, parents) }
      {identity, length}
    end

    private def transition_for(table : LexerBuilder::Tables, state : Int32, byte : UInt8) : Int32
      return -1 if state < 0
      table.transitions[state][byte]
    end

    private def accepts?(table : LexerBuilder::Tables, state : Int32) : Bool
      state >= 0 && table.accept[state] >= 0
    end

    private def witness_for(key : ProductKey, parents : Hash(ProductKey, Tuple(ProductKey, UInt8))) : String
      bytes = [] of UInt8
      current = key
      while parent = parents[current]?
        previous, byte = parent
        bytes << byte
        current = previous
      end
      bytes.reverse!
      String.build do |io|
        bytes.each { |value| io.write_byte(value) }
      end
    end

    private def matched_lengths(
      left : LexerBuilder::Tables,
      right : LexerBuilder::Tables,
      witness : String,
    ) : Tuple(Int32, Int32)
      bytes = witness.to_slice
      {match_length(left, bytes), match_length(right, bytes)}
    end

    private def match_length(table : LexerBuilder::Tables, bytes : Slice(UInt8)) : Int32
      state = 0
      best = 0
      bytes.each_with_index do |byte, index|
        state = transition_for(table, state, byte)
        break if state < 0
        best = index + 1 if accepts?(table, state)
      end
      best
    end

    private def resolve(conflict : LexicalConflict) : Nil
      if precedence_entry = matching_precedence(conflict)
        index, precedence = precedence_entry
        if winner = winner_for_precedence(conflict, precedence)
          @used_precedence_indices.add(index)
          conflict.resolution = :resolved
          conflict.winner = winner
          conflict.operator = precedence.operator
          return
        end
      end
      if tied?(conflict)
        conflict.resolution = :tied
      elsif no_tied?(conflict)
        conflict.resolution = :no_tie
      end
    end

    private def matching_precedence(conflict : LexicalConflict) : Tuple(Int32, LexerSpec::LexicalPrecedence)?
      @spec.lexical_precedences.each_with_index do |entry, index|
        next unless related_pair?(entry.left, entry.right, conflict)
        matches = case conflict.kind
                  when :identity then entry.identity?
                  when :length   then !entry.length_mode.nil?
                  else                false
                  end
        return {index, entry} if matches
      end
      nil
    end

    private def related_pair?(left : String, right : String, conflict : LexicalConflict) : Bool
      (left == conflict.left && right == conflict.right) ||
        (left == conflict.right && right == conflict.left)
    end

    private def winner_for_precedence(conflict : LexicalConflict, precedence : LexerSpec::LexicalPrecedence) : String?
      case conflict.kind
      when :identity
        precedence.right
      when :length
        case precedence.length_mode
        when :right
          precedence.right
        when :longest
          conflict.left_length >= conflict.right_length ? conflict.left : conflict.right
        when :shortest
          conflict.left_length <= conflict.right_length ? conflict.left : conflict.right
        end
      end
    end

    private def tied?(conflict : LexicalConflict) : Bool
      @spec.lexical_ties.any? { |tie| declaration_applies?(tie.left, tie.right, conflict) }
    end

    private def no_tied?(conflict : LexicalConflict) : Bool
      @spec.lexical_no_ties.any? { |tie| declaration_applies?(tie.left, tie.right, conflict) }
    end

    private def declaration_applies?(left_operand : String, right_operand : String, conflict : LexicalConflict) : Bool
      left_names = operand_names(left_operand)
      right_names = operand_names(right_operand)
      (left_names.includes?(conflict.left) && right_names.includes?(conflict.right)) ||
        (left_names.includes?(conflict.right) && right_names.includes?(conflict.left))
    end

    private def operand_names(name : String) : Array(String)
      if name == "yyall"
        names = @spec.token_patterns.compact_map { |pattern| pattern.token? ? pattern.name : nil }
        names.uniq!
        names
      elsif members = @spec.symbol_sets[name]?
        members
      else
        [name]
      end
    end
  end
end
