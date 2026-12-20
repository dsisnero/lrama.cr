module Lrama
  class Lexer
    module Token
      class Tag < Base
        def member
          raise "Unexpected Tag format (#{s_value})" if s_value.empty?
          s_value[1, Math.max(0, s_value.size - 2)]
        end
      end
    end
  end
end
