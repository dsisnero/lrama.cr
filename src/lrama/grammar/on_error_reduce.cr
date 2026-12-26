module Lrama
  class Grammar
    class OnErrorReduce
      getter id : Lexer::Token::Ident
      getter priority : Int32
      getter location : Lexer::Location

      def initialize(@id : Lexer::Token::Ident, @priority : Int32, @location : Lexer::Location)
      end
    end
  end
end
