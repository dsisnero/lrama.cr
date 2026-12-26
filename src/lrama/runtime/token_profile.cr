module Lrama
  module Runtime
    struct TokenProfile
      getter symbols : Array(Int32)
      getter state_id : Int32?

      def initialize(symbols : Enumerable(Int32), @state_id : Int32? = nil)
        list = symbols.to_a
        list.uniq!
        list.sort!
        @symbols = list
      end

      def includes?(symbol : Int32) : Bool
        @symbols.includes?(symbol)
      end

      def empty? : Bool
        @symbols.empty?
      end
    end
  end
end
