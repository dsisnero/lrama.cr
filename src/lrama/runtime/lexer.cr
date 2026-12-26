module Lrama
  module Runtime
    module Lexer
      abstract def next_token : Token

      def next_token_for(profile : TokenProfile) : Token
        next_token
      end

      def diagnostic_source : String?
        nil
      end
    end

    # Lexer interface for parsers with declared semantic value types.
    module TypedLexer(V)
      abstract def next_token : TypedToken(V)

      def next_token_for(profile : TokenProfile) : TypedToken(V)
        next_token
      end

      def diagnostic_source : String?
        nil
      end
    end
  end
end
