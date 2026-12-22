module Lrama
  module Runtime
    module Lexer
      abstract def next_token : Token
    end

    # Lexer interface for parsers with declared semantic value types.
    module TypedLexer(V)
      abstract def next_token : TypedToken(V)
    end
  end
end
