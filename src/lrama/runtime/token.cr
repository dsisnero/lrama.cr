module Lrama
  module Runtime
    alias Value = (Int32 | Int64 | Float32 | Float64 | Bool | String | Char | Symbol | Slice(UInt8))?

    struct Token
      getter sym : Int32
      getter value : Value
      getter location : Location?

      def initialize(@sym : Int32, @value : Value = nil, @location : Location? = nil)
      end
    end

    # A token carrying a declared semantic value without erasing its type or identity.
    struct TypedToken(V)
      getter sym : Int32
      getter value : V?
      getter location : Location?

      def initialize(@sym : Int32, @value : V? = nil, @location : Location? = nil)
      end
    end
  end
end
