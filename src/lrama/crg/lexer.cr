require "../lexer/location"
require "../lexer/grammar_file"
require "../parse_error"
require "../native_code"

module Lrama
  module Crg
    struct Token
      getter kind : Symbol
      getter text : String
      getter raw : String
      getter location : Lrama::Lexer::Location

      def initialize(@kind : Symbol, @text : String, @raw : String, @location : Lrama::Lexer::Location)
      end

      def eof? : Bool
        kind == :EOF
      end

      def punct?(value : String) : Bool
        kind == :PUNCT && text == value
      end

      def word?(value : String) : Bool
        kind == :IDENT && text == value
      end
    end

    struct FencedCode
      getter code : String
      getter location : Lrama::Lexer::Location

      def initialize(@code : String, @location : Lrama::Lexer::Location)
      end
    end

    struct DoBlock
      getter param : String
      getter code : String
      getter location : Lrama::Lexer::Location

      def initialize(@param : String, @code : String, @location : Lrama::Lexer::Location)
      end
    end

    class Lexer
      BLOCK_OPENERS = Set{
        "do", "if", "unless", "case", "begin", "while", "until",
        "for", "def", "class", "module", "struct", "lib", "macro",
        "union", "enum", "annotation", "select",
      }

      def initialize(@file : Lrama::Lexer::GrammarFile)
        @source = @file.text
        @chars = @source.chars
        @index = 0
        @line = 1
        @column = 0
      end

      def next_token : Token
        skip_trivia
        start_line = @line
        start_column = @column
        if eof?
          return Token.new(:EOF, "", "", location(start_line, start_column))
        end

        char = current_char
        if char == '"'
          scan_string(start_line, start_column)
        elsif char == '/'
          scan_regex(start_line, start_column)
        elsif ascii_letter?(char) || char == '_'
          scan_ident(start_line, start_column)
        elsif char.ascii_number?
          scan_integer(start_line, start_column)
        else
          scan_punct(start_line, start_column)
        end
      end

      def read_action_after_arrow(locals : Array(String) = [] of String) : Action
        skip_reserved_whitespace
        if text_at?("<<<")
          fenced = read_fenced_after_opening(locals)
          Action.new(fenced.code, fenced.location, true)
        else
          if eof? || current_char == '|'
            error("expected action expression after =>")
          end
          start_index = @index
          start_line = @line
          start_column = @column
          scanner = Lrama::NativeCode::Scanner.new(@source, @index, locals: locals)
          while token = native_token(scanner)
            if token.kind == :newline
              consume_to(token.finish) if token.finish > token.start + 1
              break
            end
            consume_to(token.finish)
          end
          code = @chars[start_index...@index].join.rstrip
          error("empty action expression") if code.empty?
          Action.new(dedent_code(code, locals), location(start_line, start_column), false)
        end
      end

      def read_fenced_code_after_keyword : FencedCode
        skip_reserved_whitespace
        unless text_at?("<<<")
          error("expected <<< fenced code block")
        end
        read_fenced_after_opening
      end

      # ameba:disable Metrics/CyclomaticComplexity
      def read_do_block : DoBlock
        skip_inline_whitespace
        param = "text"
        if !eof? && current_char == '|'
          consume_char
          start = @index
          while !eof? && current_char != '|' && current_char != '\n'
            consume_char
          end
          error("unterminated do block parameter list") if eof? || current_char != '|'
          param = @chars[start...@index].join.strip
          error("empty do block parameter") if param.empty?
          consume_char
        end
        body_start = @index
        body_line = @line
        body_column = @column
        depth = 1
        scanner = Lrama::NativeCode::Scanner.new(@source, @index, locals: [param])
        while token = native_token(scanner)
          consume_to(token.finish)
          next unless token.kind == :word
          word = token.text
          modifier = {"if", "unless", "while", "until"}.includes?(word) && !token.operand
          if BLOCK_OPENERS.includes?(word) && !modifier
            depth += 1
          elsif word == "end"
            depth -= 1
            if depth == 0
              code = @chars[body_start...token.start].join
              loc = Lrama::Lexer::Location.new(@file, body_line, body_column, @line, @column)
              return DoBlock.new(param, normalize_code(code, [param]), loc)
            end
          end
        end
        error("unterminated do block")
      end

      private def scan_string(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        consume_char # opening quote
        decoded = String::Builder.new
        until eof?
          char = current_char
          if char == '"'
            consume_char
            raw = @chars[start_index...@index].join
            return Token.new(:STRING, decoded.to_s, raw, location(start_line, start_column))
          elsif char == '\\'
            consume_char
            error("unterminated string escape") if eof?
            escaped = consume_char
            decoded << decode_escape(escaped)
          elsif char == '\n'
            error("unterminated string literal")
          else
            decoded << consume_char
          end
        end
        error("unterminated string literal")
      end

      private def scan_regex(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        consume_char # opening slash
        pattern_start = @index
        escaped = false
        until eof?
          char = current_char
          if escaped
            escaped = false
            consume_char
          elsif char == '\\'
            escaped = true
            consume_char
          elsif char == '/'
            pattern = @chars[pattern_start...@index].join
            consume_char
            raw = @chars[start_index...@index].join
            return Token.new(:REGEX, pattern, raw, location(start_line, start_column))
          elsif char == '\n'
            error("unterminated regex literal")
          else
            consume_char
          end
        end
        error("unterminated regex literal")
      end

      private def scan_ident(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        while !eof? && (ascii_letter?(current_char) || current_char.ascii_number? || current_char == '_')
          consume_char
        end
        raw = @chars[start_index...@index].join
        Token.new(:IDENT, raw, raw, location(start_line, start_column))
      end

      private def scan_integer(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        while !eof? && current_char.ascii_number?
          consume_char
        end
        raw = @chars[start_index...@index].join
        Token.new(:INTEGER, raw, raw, location(start_line, start_column))
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def scan_punct(start_line : Int32, start_column : Int32) : Token
        if text_at?("<<<") || text_at?(">>>") || text_at?("::") || text_at?("=>") ||
           text_at?("<=") || text_at?(">=")
          raw = @chars[@index...(@index + 3 <= @chars.size && (text_at?("<<<") || text_at?(">>>")) ? @index + 3 : @index + 2)].join
          3.times { consume_char } if raw.size == 3
          2.times { consume_char } if raw.size == 2
          return Token.new(:PUNCT, raw, raw, location(start_line, start_column))
        end
        char = current_char
        unless ",|(){}[]:@?*+;.=<>-!~".includes?(char)
          error("unexpected character #{char.inspect}")
        end
        consume_char
        raw = char.to_s
        Token.new(:PUNCT, raw, raw, location(start_line, start_column))
      end

      private def read_fenced_after_opening(locals : Array(String) = [] of String) : FencedCode
        # current position is at <<<
        3.times { consume_char }
        skip_inline_whitespace
        if !eof? && current_char == '\n'
          consume_char
        end
        body_start = @index
        body_line = @line
        body_column = @column
        at_line_start = true
        scanner = Lrama::NativeCode::Scanner.new(@source, @index, locals: locals)
        while !eof?
          if at_line_start && text_at?(">>>")
            3.times { consume_char }
            code = strip_closing_indent(@chars[body_start...(@index - 3)].join)
            loc = Lrama::Lexer::Location.new(@file, body_line, body_column, @line, @column)
            return FencedCode.new(normalize_code(code, locals), loc)
          end
          token = native_token(scanner) || break
          consume_to(token.finish)
          unless token.kind == :space && at_line_start
            at_line_start = token.text.ends_with?('\n')
          end
        end
        error("unterminated <<< fenced block")
      end

      private def native_token(scanner : Lrama::NativeCode::Scanner) : Lrama::NativeCode::Token?
        scanner.next_token
      rescue ex : Lrama::NativeCode::Error
        prefix = @chars[0...ex.offset]
        line = prefix.count('\n') + 1
        column = if last_newline = prefix.rindex('\n')
                   prefix.size - last_newline - 1
                 else
                   prefix.size
                 end
        site = Lrama::Lexer::Location.new(@file, line, column, line, column + 1)
        raise ParseError.new(site.generate_error_message(ex.message || "invalid native code"))
      end

      private def consume_to(finish : Int32) : Nil
        while @index < finish
          consume_char
        end
      end

      private def strip_closing_indent(code : String) : String
        # The closing line's leading whitespace was not part of the body only if
        # it was consumed after the last newline; split it away.
        if index = code.rindex('\n')
          tail = code[(index + 1)..]
          return code[0..index] if tail.strip.empty?
        end
        code
      end

      private def skip_trivia
        loop do
          skip_inline_whitespace
          if !eof? && current_char == '\n'
            consume_char
          elsif !eof? && current_char == '#'
            consume_comment
          else
            break
          end
        end
      end

      private def skip_reserved_whitespace
        loop do
          skip_inline_whitespace
          if !eof? && current_char == '\n'
            consume_char
          elsif !eof? && current_char == '#'
            consume_comment
          else
            break
          end
        end
      end

      private def skip_inline_whitespace
        while !eof? && (current_char == ' ' || current_char == '\t' || current_char == '\r')
          consume_char
        end
      end

      private def consume_comment
        while !eof? && current_char != '\n'
          consume_char
        end
      end

      private def decode_escape(char : Char) : Char
        case char
        when 'n' then '\n'
        when 't' then '\t'
        when 'r' then '\r'
        when 'f' then '\f'
        when 'v' then '\v'
        when '0' then '\0'
        else          char
        end
      end

      private def normalize_code(code : String, locals : Array(String) = [] of String) : String
        lines = code.split('\n')
        while lines.first?.try(&.strip) == ""
          lines.shift
        end
        while lines.last?.try(&.strip) == ""
          lines.pop
        end
        return "" if lines.empty?
        dedent_code(lines.join("\n"), locals)
      end

      private def dedent_code(code : String, locals : Array(String) = [] of String) : String
        Lrama::NativeCode.dedent(code, locals: locals)
      end

      private def text_at?(text : String) : Bool
        chars = text.chars
        return false if @index + chars.size > @chars.size
        chars.each_with_index do |char, offset|
          return false unless @chars[@index + offset] == char
        end
        true
      end

      private def eof? : Bool
        @index >= @chars.size
      end

      private def current_char : Char
        @chars[@index]
      end

      private def consume_char : Char
        char = @chars[@index]
        @index += 1
        if char == '\n'
          @line += 1
          @column = 0
        else
          @column += 1
        end
        char
      end

      private def ascii_letter?(char : Char) : Bool
        (char >= 'a' && char <= 'z') || (char >= 'A' && char <= 'Z')
      end

      private def location(start_line : Int32, start_column : Int32) : Lrama::Lexer::Location
        Lrama::Lexer::Location.new(@file, start_line, start_column, @line, @column)
      end

      private def error(message : String)
        loc = location(@line, @column)
        raise ParseError.new(loc.generate_error_message(message))
      end
    end
  end
end
