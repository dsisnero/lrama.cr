module Lrama
  class Grammar
    class Type
      getter id : Symbol::Id
      getter tag : Lexer::Token::Tag?

      def initialize(*, @id : Symbol::Id, @tag : Lexer::Token::Tag?)
      end

      # Match upstream declaration equality, including the runtime class guard.
      def ==(other : Type) : Bool
        self.class == other.class && id == other.id && tag == other.tag
      end
    end
  end
end
