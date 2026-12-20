module Lrama
  class Grammar
    class Printer
      property ident_or_tags : Array(Lexer::Token::Base)
      property token_code : Lexer::Token::UserCode
      property lineno : Int32

      def initialize(
        @ident_or_tags : Array(Lexer::Token::Base),
        @token_code : Lexer::Token::UserCode,
        @lineno : Int32,
      )
      end

      # Native compatibility readers for the former root CodeDeclaration view.
      def targets : Array(Lexer::Token::Base)
        ident_or_tags
      end

      def code : Lexer::Token::UserCode
        token_code
      end

      def translated_code(tag : Lexer::Token::Tag)
        Code::PrinterCode.new(:printer, token_code, tag).translated_code
      end
    end
  end
end
