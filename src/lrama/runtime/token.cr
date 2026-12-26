module Lrama
  module Runtime
    alias Value = (Int32 | Int64 | Float32 | Float64 | Bool | String | Char | Symbol | Slice(UInt8))?

    struct Token
      getter sym : Int32
      getter value : Value
      getter location : Location?
      getter byte_start : Int32?
      getter byte_end : Int32?

      def initialize(
        @sym : Int32,
        @value : Value = nil,
        @location : Location? = nil,
        @byte_start : Int32? = nil,
        @byte_end : Int32? = nil,
      )
      end

      def byte_range : Range(Int32, Int32)?
        start = @byte_start
        ending = @byte_end
        return unless start && ending && ending >= start
        start...ending
      end
    end

    # A token carrying a declared semantic value without erasing its type or identity.
    struct TypedToken(V)
      getter sym : Int32
      getter value : V?
      getter location : Location?
      getter byte_start : Int32?
      getter byte_end : Int32?

      def initialize(
        @sym : Int32,
        @value : V? = nil,
        @location : Location? = nil,
        @byte_start : Int32? = nil,
        @byte_end : Int32? = nil,
      )
      end

      def byte_range : Range(Int32, Int32)?
        start = @byte_start
        ending = @byte_end
        return unless start && ending && ending >= start
        start...ending
      end
    end
  end
end
