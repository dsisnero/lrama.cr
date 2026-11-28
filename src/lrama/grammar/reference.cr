module Lrama
  class Grammar
    # Shared mutable action reference, matching upstream Struct object semantics.
    class Reference
      property type : ::Symbol
      property name : String?
      property number : Int32?
      property index : Int32?
      property ex_tag : Lexer::Token::Base?
      property first_column : Int32
      property last_column : Int32

      def initialize(
        @type : ::Symbol,
        @first_column : Int32,
        @last_column : Int32,
        @name : String? = nil,
        @number : Int32? = nil,
        @index : Int32? = nil,
        @ex_tag : Lexer::Token::Base? = nil,
      )
      end

      def value : (String | Int32)?
        name || number
      end

      def ==(other : Reference) : Bool
        self.class == other.class && type == other.type && name == other.name &&
          number == other.number && index == other.index && ex_tag == other.ex_tag &&
          first_column == other.first_column && last_column == other.last_column
      end

      def hash(hasher)
        tag = ex_tag
        # Token equality uses runtime class and text, not token object identity.
        {self.class, type, name, number, index, tag.try(&.class), tag.try(&.s_value), first_column, last_column}.hash(hasher)
      end
    end
  end
end
