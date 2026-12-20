module Lrama
  class Grammar
    class Union
      getter code : Code::NoReferenceCode
      getter lineno : Int32

      def initialize(@code : Code::NoReferenceCode, @lineno : Int32)
      end

      def initialize(code : Lexer::Token::UserCode, lineno : Int32)
        initialize(Code::NoReferenceCode.new(:union, code), lineno)
      end

      def braces_less_code
        code.s_value
      end
    end
  end
end
