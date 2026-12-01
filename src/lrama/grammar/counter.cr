require "big"

module Lrama
  class Grammar
    class Counter
      @number : Int32 | BigInt

      def initialize(number : Int)
        @number = if Int32::MIN <= number <= Int32::MAX
                    number.to_i32
                  else
                    number.to_big_i
                  end
      end

      def increment : Int32 | BigInt
        value = @number
        @number = if value.is_a?(Int32) && value < Int32::MAX
                    value + 1
                  else
                    value.to_big_i + 1
                  end
        value
      end

      # Grammar/state rule IDs remain bounded. Reject before consuming a value.
      def increment_rule_id : Int32
        value = @number
        unless Int32::MIN <= value <= Int32::MAX
          raise OverflowError.new("Rule ID #{value} is outside the Int32 range")
        end
        increment
        value.to_i32
      end
    end
  end
end
