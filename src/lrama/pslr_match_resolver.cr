module Lrama
  # Complete PSLR match selection at one scanner prefix. This is shared by
  # scanner-row construction and state-compatibility comparisons.
  class PslrMatchResolver
    def initialize(@precedences : Array(LexerSpec::LexicalPrecedence))
    end

    def resolve(shorter : Array(String), best : String?, current : Array(String)) : Tuple(String?, Bool)
      return {best, false} if current.empty?
      if best && current.all? { |token| length_wins?(best, token, false) }
        return {best, false}
      end
      winners = current.select do |candidate|
        current.all? { |other| identity_wins?(candidate, other) } &&
          shorter.all? { |other| length_wins?(candidate, other, true) }
      end
      winners.size == 1 ? {winners.first, true} : {nil, false}
    end

    private def identity_wins?(winner : String, loser : String) : Bool
      return true if winner == loser
      forward = @precedences.any? { |entry| entry.identity? && entry.left == loser && entry.right == winner }
      reverse = @precedences.any? { |entry| entry.identity? && entry.left == winner && entry.right == loser }
      forward && !reverse
    end

    private def length_wins?(winner : String, loser : String, longer : Bool) : Bool
      entries = @precedences.select do |entry|
        entry.length_mode && ((entry.left == winner && entry.right == loser) || (entry.left == loser && entry.right == winner))
      end
      if winner == loser
        shortest = entries.any? { |entry| entry.length_mode == :shortest }
        return longer ? !shortest : shortest
      end
      entries.any? do |entry|
        case entry.length_mode
        when :longest  then longer
        when :shortest then !longer
        when :right    then entry.right == winner
        else                false
        end
      end
    end
  end
end
