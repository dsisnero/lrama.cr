module Lrama
  class Grammar
    module Node
      class Base
        getter location : Lexer::Location

        def initialize(*, @location : Lexer::Location)
        end

        def loc
          location
        end
      end

      module RuleRhs
        # Keep the value union separate from Action/Empty under Crystal's
        # common-ancestor type inference.
        abstract class ValueNode < Base
          abstract def name : String
          abstract def alias_name : String?

          property inline_ancestors = [] of String
        end

        class Symbol < ValueNode
          getter token : Lexer::Token::Base
          getter alias_name : String?

          def initialize(*, @token : Lexer::Token::Base, @alias_name : String? = nil, location : Lexer::Location)
            super(location: location)
          end

          def name : String
            token.text_value
          end
        end

        class InstantiateRule < ValueNode
          getter name : String
          getter args : Array(Value)
          getter alias_name : String?
          getter lhs_tag : Lexer::Token::Tag?
          getter size : Int32

          def initialize(*, @name : String, @args : Array(Value), @alias_name : String? = nil, @lhs_tag : Lexer::Token::Tag? = nil, location : Lexer::Location)
            @size = 1 + @args.sum { |arg| arg.is_a?(InstantiateRule) ? arg.size : 1 }
            super(location: location)
          end

          def expression : String
            "#{name}(#{args.map { |arg| arg.is_a?(InstantiateRule) ? arg.expression : arg.name }.join(", ")})"
          end
        end

        class Action < Base
          getter code : Lexer::Token::UserCode
          getter alias_name : String?
          getter tag : Lexer::Token::Tag?

          def initialize(*, @code : Lexer::Token::UserCode, @alias_name : String? = nil, @tag : Lexer::Token::Tag? = nil, location : Lexer::Location)
            super(location: location)
          end
        end

        class Empty < Base
        end

        class Prec < Base
          getter token : Lexer::Token::Base

          def initialize(*, @token : Lexer::Token::Base, location : Lexer::Location)
            super(location: location)
          end
        end

        alias Value = Symbol | InstantiateRule
        alias Rhs = Value | Action | Empty

        # Adapter for existing native callers; stored RHS values are always nodes.
        def self.from_token(token : Lexer::Token::Base) : Rhs
          case token
          when Lexer::Token::UserCode
            Action.new(code: token, alias_name: token.alias_name, tag: token.tag, location: token.location!)
          when Lexer::Token::Empty
            Empty.new(location: token.location!)
          else
            symbol(token)
          end
        end

        def self.symbol(token : Lexer::Token::Base) : Symbol
          Symbol.new(token: token, alias_name: token.alias_name, location: token.location!)
        end
      end
    end
  end
end

require "./node/declarations"
