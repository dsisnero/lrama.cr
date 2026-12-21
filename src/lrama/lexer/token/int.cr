require "big"

module Lrama
  class Lexer
    module Token
      class Int < Base
        @source_value : String | Int32 | BigInt
        @number : Int32 | BigInt

        def initialize(s_value : ::Int | BigInt, location : Location? = nil, alias_name : String? = nil)
          integer = s_value.to_big_i
          @number = if Int32::MIN <= integer <= Int32::MAX
                      integer.to_i32
                    else
                      integer
                    end
          @source_value = @number
          super(s_value.to_s, location, alias_name)
        end

        # Preserve the native String/value adapter; source-valued construction
        # and lexer decoding use the integer overload.
        def initialize(s_value : String, location : Location, alias_name : String? = nil)
          @source_value = s_value
          if s_value.matches?(/\A0\d+\z/)
            if s_value.includes?('8') || s_value.includes?('9')
              raise ArgumentError.new("invalid value for Integer(): #{s_value.inspect}")
            end
            @number = s_value.to_i(base: 8)
          else
            @number = s_value.to_i
          end
          super(s_value, location, alias_name)
        end

        def s_value : String | Int32 | BigInt
          @source_value
        end

        # Native grammar fields remain checked Int32 consumers of the value.
        def value : Int32
          @number.to_i32
        end

        # Grammar lexing follows source Integer(digits), including leading-zero
        # octal decoding, before exposing the token's public value.
        def self.from_lexeme(text : String, location : Location) : self
          radix = 10
          if text.matches?(/\A0\d+\z/)
            if text.includes?('8') || text.includes?('9')
              raise ArgumentError.new("invalid value for Integer(): #{text.inspect}")
            end
            radix = 8
          end
          new(BigInt.new(text, radix), location)
        end
      end
    end
  end
end
