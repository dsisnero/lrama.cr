module Lrama
  class Grammar
    struct NativeBinding
      getter name : String
      getter slot : Int32
      getter type : String

      def initialize(@name : String, @slot : Int32, @type : String)
      end
    end

    struct NativeLocationBinding
      getter name : String
      getter slot : Int32

      def initialize(@name : String, @slot : Int32)
      end
    end

    class NativeAction
      getter code : String
      getter bindings : Array(NativeBinding)
      getter location_bindings : Array(NativeLocationBinding)
      getter? uses_span : Bool
      getter? fenced : Bool
      getter line : Int32?

      def initialize(
        @code : String,
        @bindings : Array(NativeBinding) = [] of NativeBinding,
        @location_bindings : Array(NativeLocationBinding) = [] of NativeLocationBinding,
        @uses_span : Bool = false,
        @fenced : Bool = false,
        @line : Int32? = nil,
      )
      end
    end
  end
end
