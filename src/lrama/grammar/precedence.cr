module Lrama
  class Grammar
    class Precedence
      include Comparable(Precedence)
      property symbol : Grammar::Symbol?
      property s_value : String?
      property type : ::Symbol?
      property precedence : Int32?
      property lineno : Int32?
      getter used_by_lalr : Array(State::ResolvedConflict)?
      getter used_by_ielr : Array(State::ResolvedConflict)?

      # Preserve the port's original five-position construction API.
      def initialize(
        @symbol : Grammar::Symbol,
        @s_value : String,
        @type : ::Symbol,
        @precedence : Int32,
        @lineno : Int32,
      )
      end

      def initialize(
        *,
        @type : ::Symbol? = nil,
        @symbol : Grammar::Symbol? = nil,
        @precedence : Int32? = nil,
        @s_value : String? = nil,
        @lineno : Int32? = nil,
      )
      end

      def <=>(other : Precedence) : Int32?
        left = precedence
        right = other.precedence
        return left <=> right if left && right
        left.nil? && right.nil? ? 0 : nil
      end

      # Ruby raises on incomparable ranks; Crystal's Comparable returns false.
      def <(other : Precedence) : Bool
        comparison!(other) < 0
      end

      def <=(other : Precedence) : Bool
        comparison!(other) <= 0
      end

      def >(other : Precedence) : Bool
        comparison!(other) > 0
      end

      def >=(other : Precedence) : Bool
        comparison!(other) >= 0
      end

      private def comparison!(other : Precedence) : Int32
        (self <=> other) || raise ArgumentError.new("comparison of #{self.class} with #{other.class} failed")
      end

      def mark_used_by_lalr(resolved_conflict : State::ResolvedConflict)
        uses = @used_by_lalr ||= [] of State::ResolvedConflict
        uses << resolved_conflict
      end

      def mark_used_by_ielr(resolved_conflict : State::ResolvedConflict)
        uses = @used_by_ielr ||= [] of State::ResolvedConflict
        uses << resolved_conflict
      end

      def used_by_lalr_count : Int32
        @used_by_lalr.try(&.size) || 0
      end

      def used_by_ielr_count : Int32
        @used_by_ielr.try(&.size) || 0
      end

      def used_by?
        used_by_lalr? || used_by_ielr?
      end

      def used_by_lalr?
        used_by_lalr_count > 0
      end

      def used_by_ielr?
        used_by_ielr_count > 0
      end
    end
  end
end
