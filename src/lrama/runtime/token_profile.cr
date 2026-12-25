module Lrama
  module Runtime
    struct TokenProfile
      getter symbols : Array(Int32)

      def initialize(symbols : Enumerable(Int32))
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
