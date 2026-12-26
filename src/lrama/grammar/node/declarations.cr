# Declaration nodes are the canonical parser output.
module Lrama
  class Grammar
    module Node
      class DefineDecl < Base
        getter variable : String
        getter value : String?

        def initialize(*, @variable : String, @value : String?, location : Lexer::Location)
          super(location: location)
        end
      end

      class ExpectDecl < Base
        getter number : Int32

        def initialize(*, @number : Int32, location : Lexer::Location)
          super(location: location)
        end
      end

      class CodeDecl < Base
        getter id : Lexer::Token::Ident
        getter code : Lexer::Token::UserCode

        def initialize(*, @id : Lexer::Token::Ident, @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class Token < Base
        getter id : Lexer::Token::Base
        getter token_id : Int32?
        getter alias_name : String?
        property tag : Lexer::Token::Tag?

        def initialize(*, @id : Lexer::Token::Base, @token_id : Int32? = nil, @alias_name : String? = nil, @tag : Lexer::Token::Tag? = nil, location : Lexer::Location)
          super(location: location)
        end
      end

      class Symbol < Base
        getter id : Lexer::Token::Base
        property tag : Lexer::Token::Tag?

        def initialize(*, @id : Lexer::Token::Base, @tag : Lexer::Token::Tag? = nil, location : Lexer::Location)
          super(location: location)
        end
      end

      class TokenDecl < Base
        getter tokens : Array(Token)

        def initialize(*, @tokens : Array(Token), location : Lexer::Location)
          super(location: location)
        end
      end

      class TypeDecl < Base
        getter symbols : Array(Symbol)

        def initialize(*, @symbols : Array(Symbol), location : Lexer::Location)
          super(location: location)
        end

        # Native view of the canonical symbol nodes.
        def tokens
          symbols.map(&.id)
        end
      end

      class NtermDecl < Base
        getter symbols : Array(Symbol)

        def initialize(*, @symbols : Array(Symbol), location : Lexer::Location)
          super(location: location)
        end

        # Native view of the canonical symbol nodes.
        def tokens
          symbols.map(&.id)
        end
      end

      class PrecedenceDecl < Base
        getter type : ::Symbol
        getter tokens : Array(Token)
        getter number : Int32

        def initialize(*, @type : ::Symbol, @tokens : Array(Token), @number : Int32, location : Lexer::Location)
          super(location: location)
        end
      end

      class Rule < Base
        getter id : Lexer::Token::Base
        getter alias_name : String?
        getter rhs : Array(Base)
        property native_action : Grammar::NativeAction?

        def initialize(*, @id : Lexer::Token::Base, @alias_name : String? = nil, @rhs : Array(Base), @native_action : Grammar::NativeAction? = nil, location : Lexer::Location)
          super(location: location)
        end
      end

      class ParameterizedRule < Base
        getter name : String
        getter parameters : Array(Lexer::Token::Base)
        getter tag : Lexer::Token::Tag?
        getter rhs_list : Array(Array(Base))
        # Preserve the upstream metadata reader name.
        # ameba:disable Naming/QueryBoolMethods
        getter is_inline : Bool

        def initialize(*, @name : String, @parameters : Array(Lexer::Token::Base), @tag : Lexer::Token::Tag? = nil, @rhs_list : Array(Array(Base)), @is_inline : Bool, location : Lexer::Location)
          super(location: location)
        end
      end

      class NativeLexerDecl < Base
        getter code : Lexer::Token::UserCode

        def initialize(*, @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class NativeToken < Base
        getter token : Lexer::TokenValue
        getter section : ::Symbol

        def initialize(*, @token : Lexer::TokenValue, @section : ::Symbol, location : Lexer::Location)
          super(location: location)
        end
      end

      class PrologueDecl < Base
        getter code : Lexer::Token::UserCode

        def initialize(*, @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class EpilogueDecl < Base
        getter code : Lexer::Token::UserCode

        def initialize(*, @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class UnionDecl < Base
        getter code : Lexer::Token::UserCode

        def initialize(*, @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class InitialActionDecl < Base
        getter code : Lexer::Token::UserCode

        def initialize(*, @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class RequireDecl < Base
      end

      class LocationsDecl < Base
      end

      class NoStdlibDecl < Base
      end

      class LexParamDecl < Base
        getter params : Array(Lexer::Token::UserCode)

        def initialize(*, @params : Array(Lexer::Token::UserCode), location : Lexer::Location)
          super(location: location)
        end
      end

      class ParseParamDecl < Base
        getter params : Array(Lexer::Token::UserCode)

        def initialize(*, @params : Array(Lexer::Token::UserCode), location : Lexer::Location)
          super(location: location)
        end
      end

      class ParamDecl < Base
        getter params : Array(Lexer::Token::UserCode)

        def initialize(*, @params : Array(Lexer::Token::UserCode), location : Lexer::Location)
          super(location: location)
        end
      end

      class DestructorDecl < Base
        getter ident_or_tags : Array(Lexer::Token::Base)
        getter code : Lexer::Token::UserCode

        def initialize(*, @ident_or_tags : Array(Lexer::Token::Base), @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class PrinterDecl < Base
        getter ident_or_tags : Array(Lexer::Token::Base)
        getter code : Lexer::Token::UserCode

        def initialize(*, @ident_or_tags : Array(Lexer::Token::Base), @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class ErrorTokenDecl < Base
        getter ident_or_tags : Array(Lexer::Token::Base)
        getter code : Lexer::Token::UserCode

        def initialize(*, @ident_or_tags : Array(Lexer::Token::Base), @code : Lexer::Token::UserCode, location : Lexer::Location)
          super(location: location)
        end
      end

      class OnErrorReduceDecl < Base
        getter ids : Array(Lexer::Token::Ident)

        def initialize(*, @ids : Array(Lexer::Token::Ident), location : Lexer::Location)
          super(location: location)
        end
      end

      class StartDecl < Base
        getter id : Lexer::Token::Ident

        def initialize(*, @id : Lexer::Token::Ident, location : Lexer::Location)
          super(location: location)
        end
      end

      class AfterShiftDecl < Base
        getter id : Lexer::Token::Ident

        def initialize(*, @id : Lexer::Token::Ident, location : Lexer::Location)
          super(location: location)
        end
      end

      class BeforeReduceDecl < Base
        getter id : Lexer::Token::Ident

        def initialize(*, @id : Lexer::Token::Ident, location : Lexer::Location)
          super(location: location)
        end
      end

      class AfterReduceDecl < Base
        getter id : Lexer::Token::Ident

        def initialize(*, @id : Lexer::Token::Ident, location : Lexer::Location)
          super(location: location)
        end
      end

      class AfterShiftErrorTokenDecl < Base
        getter id : Lexer::Token::Ident

        def initialize(*, @id : Lexer::Token::Ident, location : Lexer::Location)
          super(location: location)
        end
      end

      class AfterPopStackDecl < Base
        getter id : Lexer::Token::Ident

        def initialize(*, @id : Lexer::Token::Ident, location : Lexer::Location)
          super(location: location)
        end
      end
    end
  end
end
