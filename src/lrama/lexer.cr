require "string_scanner"
{% if flag?(:use_logos_lexer) %}
  require "logos"
{% end %}

require "./lexer/grammar_file"
require "./lexer/location"
require "./lexer/token"
require "./parse_error"

module Lrama
  class Lexer
    alias LexerToken = Tuple(String, Token::Token) |
                       Tuple(Symbol, Token::Tag) |
                       Tuple(Symbol, Token::Char) |
                       Tuple(Symbol, Token::Str) |
                       Tuple(Symbol, Token::Int) |
                       Tuple(Symbol, Token::Ident)
    alias CToken = Tuple(Symbol, Token::UserCode)
    alias TokenValue = LexerToken | CToken

    getter head_line : Int32
    getter head_column : Int32
    getter line : Int32
    getter status : Symbol
    property end_symbol : String?
    property? lexer_spec_body : Bool = false

    SYMBOLS        = ["%{", "%}", "%%", "{", "}", "[", "]", "(", ")", ",", ":", "|", ";"]
    PERCENT_TOKENS = [
      "%union",
      "%token",
      "%type",
      "%nterm",
      "%left",
      "%right",
      "%nonassoc",
      "%expect",
      "%define",
      "%require",
      "%printer",
      "%destructor",
      "%lex-param",
      "%parse-param",
      "%param",
      "%initial-action",
      "%precedence",
      "%prec",
      "%error-token",
      "%before-reduce",
      "%after-reduce",
      "%after-shift-error-token",
      "%after-shift",
      "%after-pop-stack",
      "%empty",
      "%code",
      "%rule",
      "%no-stdlib",
      "%inline",
      "%locations",
      "%categories",
      "%start",
      "%lexer",
    ]

    IDENTIFIER_PATTERN = /[a-zA-Z_.][-a-zA-Z0-9_.]*/
    TAG_PATTERN        = /<[a-zA-Z_][a-zA-Z0-9_]*(?:(?:\.|->)[a-zA-Z_][a-zA-Z0-9_]*)*>/
    STRING_PATTERN     = /"(?:\\.|[^"\\\n])*"/

    @grammar_file : GrammarFile
    @scanner : StringScanner
    @head : Int32
    {% if flag?(:use_logos_lexer) %}
      @logos_lexer : Logos::Lexer(LogosToken, String, Logos::NoExtras, Nil)?
    {% end %}

    def initialize(@grammar_file : GrammarFile)
      @scanner = StringScanner.new(grammar_file.text)
      @head_column = @head = @scanner.offset
      @head_line = @line = 1
      @status = :initial
      @end_symbol = nil
    end

    def next_token : TokenValue?
      case status
      when :initial
        {% if flag?(:use_logos_lexer) %}
          lex_token_with_logos
        {% else %}
          lex_token
        {% end %}
      when :c_declaration
        lex_c_code
      end
    end

    def status=(value : Symbol)
      return if @status == value

      @status = value
    end

    def column
      current_offset - @head
    end

    def location
      Location.new(
        grammar_file: @grammar_file,
        first_line: head_line,
        first_column: head_column,
        last_line: line,
        last_column: column
      )
    end

    def lex_token : LexerToken?
      consume_whitespace_and_comments
      reset_first_position

      return if @scanner.eos?

      scan_symbol ||
        scan_percent ||
        scan_operator ||
        scan_tag ||
        scan_character ||
        scan_string ||
        scan_integer ||
        scan_identifier ||
        raise ParseError.new(location.generate_error_message("Unexpected token"))
    end

    def lex_c_code : CToken
      nested = 0
      end_sym = end_symbol || raise "end_symbol is not set"
      reset_first_position
      io = String::Builder.new

      until @scanner.eos?
        # Ruby's \Z stops before a final newline as well as at end of input.
        if end_sym == "\\Z" && @scanner.check(/\n\z/)
          return {:C_DECLARATION, Token::UserCode.new(io.to_s, location: location)}
        end
        if end_sym == "}" && nested == 0 && @scanner.check(/}/)
          return {:C_DECLARATION, Token::UserCode.new(io.to_s, location: location)}
        end
        if end_sym != "}" && end_sym != "\\Z" && @scanner.check(end_sym)
          return {:C_DECLARATION, Token::UserCode.new(io.to_s, location: location)}
        end
        nested = scan_c_code_chunk(io, nested)
      end

      code = io.to_s

      if end_sym == "\\Z"
        return {:C_DECLARATION, Token::UserCode.new(code, location: location)}
      end

      raise ParseError.new(location.generate_error_message("Unexpected code: #{code}"))
    end

    {% if flag?(:use_logos_lexer) %}
      Logos.define LogosToken do
        error_type Nil

        regex "%\\{|%\\}|%%|%[a-zA-Z][a-zA-Z\\-]*", :PercentToken

        token "{", :LBrace
        token "}", :RBrace
        token "[", :LBracket
        token "]", :RBracket
        token "(", :LParen
        token ")", :RParen
        token ",", :Comma
        token ":", :Colon
        token "|", :Pipe
        token ";", :Semi
        token "?", :QMark
        token "+", :Plus
        token "*", :Star

        regex "<[a-zA-Z_][a-zA-Z0-9_]*(?:(?:\\.|->)[a-zA-Z_][a-zA-Z0-9_]*)*>", :Tag
        regex "'(?:[^'\\\\\\n]|\\\\(?:['\"?\\\\abfnrtv]|[0-7]{1,3}|x[0-9a-fA-F]+|u[0-9a-fA-F]{4}|U[0-9a-fA-F]{8}))'", :Character
        regex "\"(?:\\\\.|[^\"\\\\\\n])*\"", :String
        regex "[0-9]+", :Integer
        regex "[a-zA-Z_.][-a-zA-Z0-9_.]*", :Identifier
      end

      private def lex_token_with_logos : LexerToken?
        consume_whitespace_and_comments
        reset_first_position
        return if @scanner.eos?

        # Keep one lexer over the original input. The scanner also consumes
        # comments and user code, so synchronize before reading another token.
        lexer = @logos_lexer ||= LogosToken.lexer(@grammar_file.text)
        lexer.bump(@scanner.byte_offset - lexer.offset)
        token = lexer.next
        raise ParseError.new(location.generate_error_message("Unexpected token")) if token.is_a?(Iterator::Stop)

        result = token.as(Logos::Result(LogosToken, Nil))
        unless result.ok?
          raise ParseError.new(location.generate_error_message("Unexpected token"))
        end

        lexeme = lexer.slice
        # Logos matches candidate names; validate the shared directive boundary
        # before advancing the grammar scanner or exposing a prefix token.
        if result.unwrap.percent_token? && !SYMBOLS.includes?(lexeme) && !@scanner.check(percent_pattern)
          raise ParseError.new(location.generate_error_message("Unexpected token"))
        end
        update_line_tracking_for(lexeme, @scanner.offset)
        @scanner.skip(lexeme.size)

        convert_logos_token(result.unwrap, lexeme)
      end

      private def convert_logos_token(token : LogosToken, lexeme : String) : LexerToken
        case token
        when .percent_token?, .l_brace?, .r_brace?, .l_bracket?, .r_bracket?,
             .l_paren?, .r_paren?, .comma?, .colon?, .pipe?, .semi?,
             .q_mark?, .plus?, .star?
          {lexeme, Token::Token.new(lexeme, location: location)}
        when .tag?
          {:TAG, Token::Tag.new(lexeme, location: location)}
        when .character?
          {:CHARACTER, Token::Char.new(lexeme, location: location)}
        when .string?
          {:STRING, Token::Str.new(lexeme, location: location)}
        when .integer?
          {:INTEGER, Token::Int.from_lexeme(lexeme, location: location)}
        when .identifier?
          type = if identifier_followed_by_colon?
                   :IDENT_COLON
                 else
                   :IDENTIFIER
                 end
          {type, Token::Ident.new(lexeme, location: location)}
        else
          raise ParseError.new(location.generate_error_message("Unexpected token"))
        end
      end

      private def update_line_tracking_for(text : String, token_start : Int32)
        text.each_char.with_index do |char, index|
          next unless char == '\n'
          @line += 1
          @head = token_start + index + 1
        end
      end
    {% end %}

    private def lex_comment
      matched = @scanner.scan_until(/[\s\S]*?\*\//)
      raise ParseError.new(location.generate_error_message("Unterminated comment")) unless matched
      matched.count('\n').times { newline }
    end

    private def consume_whitespace_and_comments
      until @scanner.eos?
        case
        when @scanner.scan(/\n/)
          newline
        when @scanner.scan(/[^\S\n]+/)
        when @scanner.scan(/\/\*/)
          lex_comment
        when @scanner.scan(/\/\/.*(?<newline>\n)?/)
          newline if @scanner["newline"]?
        else
          break
        end
      end
    end

    private def scan_symbol
      matched = @scanner.scan(symbol_pattern)
      return unless matched
      {matched, Token::Token.new(matched, location: location)}
    end

    private def scan_percent
      matched = @scanner.scan(percent_pattern)
      return unless matched
      {matched, Token::Token.new(matched, location: location)}
    end

    private def scan_operator
      matched = @scanner.scan(/[\?\+\*]/)
      return unless matched
      {matched, Token::Token.new(matched, location: location)}
    end

    private def scan_tag
      matched = @scanner.scan(TAG_PATTERN)
      return unless matched
      {:TAG, Token::Tag.new(matched, location: location)}
    end

    private def scan_character
      matched = @scanner.scan(/'(?:[^'\\\n]|\\(?:['"?\\abfnrtv]|[0-7]{1,3}|x[0-9a-fA-F]+|u[0-9a-fA-F]{4}|U[0-9a-fA-F]{8}))'/)
      return {:CHARACTER, Token::Char.new(matched, location: location)} if matched
    end

    private def scan_string
      matched = @scanner.scan(STRING_PATTERN)
      return unless matched
      {:STRING, Token::Str.new(matched, location: location)}
    end

    private def scan_integer
      matched = @scanner.scan(/\d+/)
      return unless matched
      {:INTEGER, Token::Int.from_lexeme(matched, location: location)}
    end

    private def scan_identifier
      matched = @scanner.scan(IDENTIFIER_PATTERN)
      return unless matched
      token = Token::Ident.new(matched, location: location)
      type = if identifier_followed_by_colon?
               :IDENT_COLON
             else
               :IDENTIFIER
             end
      {type, token}
    end

    private def identifier_followed_by_colon? : Bool
      scanner = @scanner.dup
      skip_trivia(scanner)
      if scanner.skip('[')
        skip_trivia(scanner)
        return false unless scanner.skip(IDENTIFIER_PATTERN)
        skip_trivia(scanner)
        return false unless scanner.skip(']')
      end
      skip_trivia(scanner)
      !!scanner.skip(':')
    end

    private def skip_trivia(scanner : StringScanner)
      loop do
        case
        when scanner.skip(/\s+/)
        when scanner.skip(/\/\*[\s\S]*?\*\//)
        when scanner.skip(/\/\/.*(?:\n|$)/)
        else
          return
        end
      end
    end

    private def reset_first_position
      @head_line = line
      @head_column = column
    end

    private def newline
      @line += 1
      @head = @scanner.offset
    end

    private def current_offset
      @scanner.offset
    end

    private def symbol_pattern
      @symbol_pattern ||= Regex.new(SYMBOLS.map { |symbol| Regex.escape(symbol) }.join("|"))
    end

    private def percent_pattern
      @percent_pattern ||= Regex.new("(?:#{PERCENT_TOKENS.map { |token| Regex.escape(token) }.join("|")})(?![-a-zA-Z0-9_.])")
    end

    private def scan_c_code_chunk(io : String::Builder, nested : Int32)
      if @scanner.skip('{')
        io << '{'
        return nested + 1
      end
      if @scanner.skip('}')
        io << '}'
        return nested - 1
      end
      return nested if capture_code_fragment(io)
      if fragment = @scanner.scan(/[^"'{}\n\/%#R]+/)
        append_code_fragment(io, fragment)
      else
        consume_code_char(io)
      end
      nested
    end

    private def capture_code_fragment(io : String::Builder) : Bool
      # Match the source's C++ raw literals atomically; their contents may contain
      # quotes, braces and comment markers. The embedded Crystal lexer DSL owns
      # its own literal syntax.
      if !@lexer_spec_body && (literal = @scanner.scan(/R"([^\s()\\]{0,16})\(.*?\)\1"/m))
        append_code_fragment(io, literal)
        return true
      end
      # The embedded lexer DSL owns slash-delimited regexes and literal strings.
      if @lexer_spec_body && (pattern = @scanner.scan(/\/(?:\\.|[^\/\\\n])*\//))
        append_code_fragment(io, pattern)
        return true
      end
      if @scanner.skip("/*")
        io << "/*"
        comment = @scanner.scan_until("*/")
        raise ParseError.new(location.generate_error_message("Unterminated comment")) unless comment
        append_code_fragment(io, comment)
        return true
      end
      if comment = @scanner.scan(/\/\/(?:\\\r?\n|[^\n])*/)
        append_code_fragment(io, comment)
        return true
      end
      # Native actions/prologues use Crystal hash comments as well as C comments.
      if comment = @scanner.scan(/\#[^\n]*/)
        append_code_fragment(io, comment)
        return true
      end
      capture_code_literal(io)
    end

    private def capture_code_literal(io : String::Builder) : Bool
      if literal = @scanner.check(/"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'/m)
        if !@lexer_spec_body && literal.starts_with?('"') && literal.includes?(%q(#{))
          capture_interpolated_literal(io)
        else
          @scanner.skip(literal.size)
          append_code_fragment(io, literal)
        end
        return true
      end
      false
    end

    private def capture_interpolated_literal(io : String::Builder) : Nil
      consume_code_char(io) # opening quote
      until @scanner.eos?
        case @scanner.current_char
        when '\\'
          consume_code_char(io)
          consume_code_char(io) unless @scanner.eos?
        when '"'
          consume_code_char(io)
          return
        else
          if @scanner.skip(%q(#{))
            io << %q(#{)
            capture_interpolation_code(io)
          else
            consume_code_char(io)
          end
        end
      end
    end

    private def capture_interpolation_code(io : String::Builder) : Nil
      depth = 1
      until @scanner.eos?
        next if capture_code_fragment(io)
        case consume_code_char(io)
        when '{'
          depth += 1
        when '}'
          depth -= 1
          return if depth == 0
        end
      end
    end

    private def append_code_fragment(io : String::Builder, fragment : String)
      io << fragment
      @line += fragment.count('\n')
      if last_newline = fragment.rindex('\n')
        @head = @scanner.offset - fragment.size + last_newline + 1
      end
    end

    private def consume_code_char(io : String::Builder) : ::Char
      char = @scanner.current_char
      @scanner.skip(1)
      io << char
      newline if char == '\n'
      char
    end
  end
end
