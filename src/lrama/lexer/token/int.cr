module Lrama
  class Lexer
    module Token
      class Int < Base
        getter value : Int32

        def initialize(s_value : String, location : Location, alias_name : String? = nil)
          super(s_value, location, alias_name)
          # The source lexer uses Integer(digits), which interprets leading zero
          # as octal and rejects 8/9 before returning the token.
          if s_value.matches?(/\A0\d+\z/)
            if s_value.includes?('8') || s_value.includes?('9')
              raise ArgumentError.new("invalid value for Integer(): #{s_value.inspect}")
            end
            @value = s_value.to_i(base: 8)
          else
            @value = s_value.to_i
          end
        end
      end
    end
  end
end
